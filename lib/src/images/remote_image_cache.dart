import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utils/carina_logger.dart';
import 'image_size_floor.dart';

/// Bytes fetched for an image URL, kept on disk between launches.
///
/// Distinct from [saveImageBytes], which writes an item's permanent image.
/// Nothing here is permanent: entries are keyed by a digest of the URL, live in
/// the OS cache directory, and the least recently read of them are deleted once
/// the directory passes [maxBytes].
///
/// Carina ships no app-wide instance. A cache is constructed and passed — to
/// [RemoteImage], or to whatever an app registers it with — so a test needs no
/// static to override and two caches can never fight over one directory by
/// accident.
class RemoteImageCache {
  /// Creates a cache over the directory [directoryProvider] answers, fetching
  /// through [client].
  ///
  /// Both default to the real thing: the OS cache directory and a plain
  /// [http.Client]. An app that wants retries or a user-agent supplies a
  /// wrapping client; carina ships no fetch policy beyond [fetchTimeout].
  RemoteImageCache({
    Future<Directory> Function()? directoryProvider,
    http.Client? client,
    this.maxBytes = defaultMaxBytes,
    this.fetchTimeout = defaultFetchTimeout,
    this.directoryName = defaultDirectoryName,
  }) : _directoryProvider = directoryProvider ?? getTemporaryDirectory,
       _client = client ?? http.Client();

  /// 20 MB — far more than a user browses in a session, and small enough that
  /// an OS low-storage sweep is never provoked by it.
  static const int defaultMaxBytes = 20 * 1024 * 1024;

  /// 30 seconds, the same deadline `HttpService` holds its own requests to.
  static const Duration defaultFetchTimeout = Duration(seconds: 30);

  /// Where the bytes land under the OS cache directory.
  static const String defaultDirectoryName = 'image_cache';

  /// Ceiling for the cache directory, past which [bytesFor] evicts.
  final int maxBytes;

  /// The directory this cache owns, under the one [directoryProvider] gives.
  ///
  /// An app migrating onto carina passes the name it already shipped, so the
  /// cache a user has on disk is the cache this one reads: a rename strands
  /// every byte of it, unreadable and unevictable, and re-fetches the lot.
  final String directoryName;

  /// How long one image fetch may take.
  ///
  /// Not a policy knob so much as the thing [bytesFor]'s promise rests on: a
  /// half-open connection otherwise parks the URL in `_inFlight` for the life
  /// of the process, so the fallback never draws and a scroll-back can never
  /// refetch.
  final Duration fetchTimeout;

  final Future<Directory> Function() _directoryProvider;
  final http.Client _client;

  Directory? _dir;
  int? _bytesOnDisk;
  final Map<String, Future<Uint8List?>> _inFlight = {};

  /// Bytes for [url] — from disk when they are there, else fetched once and
  /// written through.
  ///
  /// Returns null for anything that is not a usable body (non-200, empty, a
  /// transport failure), so the caller's `errorBuilder` draws its fallback.
  /// Concurrent calls for one URL share a single fetch: twenty tiles asking at
  /// once is the normal case for a grid, and the same image often appears in
  /// more than one of them.
  Future<Uint8List?> bytesFor(String url) {
    final pending = _inFlight[url];
    if (pending != null) return pending;
    final future = _resolve(url);
    _inFlight[url] = future;
    return future.whenComplete(() => _inFlight.remove(url));
  }

  Future<Uint8List?> _resolve(String url) async {
    // The parse and the disk read are inside the try, not before it: `_trim`
    // deletes least-recently-read files while other tiles are still reading
    // them, so a cached file can go between the check and the read, and an
    // image href is third-party metadata that may not parse at all. A bad
    // address or a disk failure takes the same `return null` path a transport
    // failure does, which is what this method promises — an import that reads
    // this cache for an image must never abort over one.
    try {
      final uri = Uri.parse(url);
      // A `data:` image carries its own bytes, and asking the network for it
      // is a request that cannot succeed. Nothing is written to disk — the
      // feed that holds the URL holds the image. An icon-sized payload is no
      // image at all, exactly as it is none to the card that draws it.
      final inline = uri.data;
      if (inline != null) {
        final bytes = inline.contentAsBytes();
        return isAboveSizeFloor(bytes) ? bytes : null;
      }
      final file = File(p.join((await _directory()).path, _fileName(url)));
      if (file.existsSync()) {
        await _touch(file);
        return await file.readAsBytes();
      }
      final response = await _client.get(uri).timeout(fetchTimeout);
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) return null;
      await file.writeAsBytes(response.bodyBytes, flush: true);
      _bytesOnDisk = (_bytesOnDisk ?? 0) + response.bodyBytes.length;
      await _trim();
      return response.bodyBytes;
    } on Object catch (e) {
      CarinaLogger.warning('Image read failed: $url', error: e);
      return null;
    }
  }

  /// Marks [file] as the most recently read entry, which is the order [_trim]
  /// deletes in.
  ///
  /// The *next* whole second, not this instant: `setLastModified` truncates to
  /// whole seconds while a write records milliseconds, so stamping `now` would
  /// leave an entry read a moment ago looking older than one written in the
  /// same second — the eviction order inverted exactly where it is busiest.
  Future<void> _touch(File file) =>
      file.setLastModified(DateTime.now().add(const Duration(seconds: 1)));

  /// `sha1` of the URL, hex. A digest rather than the URL itself because an
  /// image URL carries `/` and `?`, and because path components are length
  /// limited on both platforms.
  String _fileName(String url) => '${sha1.convert(utf8.encode(url))}.img';

  Future<Directory> _directory() async {
    final existing = _dir;
    if (existing != null) return existing;
    final dir = Directory(
      p.join((await _directoryProvider()).path, directoryName),
    );
    await dir.create(recursive: true);
    _dir = dir;
    _bytesOnDisk ??= await _measure(dir);
    return dir;
  }

  Future<int> _measure(Directory dir) async {
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) total += await entity.length();
    }
    return total;
  }

  /// Deletes least-recently-read files until the directory is back inside
  /// [maxBytes]. One directory listing per overflow, not per write: the running
  /// total is kept in memory and only an overflow pays for a sort.
  ///
  /// ponytail: a listing-and-sort per overflow, fine for the hundreds of
  /// entries a browsing session writes; an on-disk index replaces it if entry
  /// counts ever reach the thousands.
  Future<void> _trim() async {
    if ((_bytesOnDisk ?? 0) <= maxBytes) return;
    final dir = await _directory();
    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File) files.add(entity);
    }
    final stats = <File, FileStat>{for (final f in files) f: await f.stat()};
    files.sort((a, b) => stats[a]!.modified.compareTo(stats[b]!.modified));
    var total = stats.values.fold<int>(0, (sum, s) => sum + s.size);
    for (final file in files) {
      if (total <= maxBytes) break;
      total -= stats[file]!.size;
      await file.delete();
    }
    _bytesOnDisk = total;
  }
}
