import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../services/http_service.dart';
import '../utils/carina_logger.dart';

/// What an app is willing to take from a URL.
///
/// Carina ships no format list. An EPUB reader, a comic shelf and a seed
/// catalogue accept different bytes, and the list of what counts is exactly
/// the knowledge that must not cross into the framework.
final class DownloadAcceptance {
  /// Accepts the dotted, lowercased [extensions], resolving a server's
  /// content type through [mimeTypes] when the URL carries no extension.
  const DownloadAcceptance({
    required this.extensions,
    this.mimeTypes = const {},
    this.validateBytes,
  });

  /// Dotted, lowercased extensions the app accepts — `.epub`, `.jpg`.
  final Set<String> extensions;

  /// MIME type to dotted extension, for a URL whose path has no extension.
  final Map<String, String> mimeTypes;

  /// Checks the first eight bytes of the finished file against the format the
  /// extension promised. Null accepts whatever arrived.
  final bool Function(String extension, List<int> head)? validateBytes;
}

/// Where a download landed, or why it did not.
final class ItemDownloadResult {
  /// The file waiting at [filePath]. The caller owns it from here.
  const ItemDownloadResult.success(this.filePath) : error = null;

  /// Nothing was saved, and [error] says why.
  const ItemDownloadResult.failure(this.error) : filePath = null;

  /// The temp file holding the downloaded bytes, or null on a failure.
  final String? filePath;

  /// What went wrong, already rendered as text, or null on a success.
  final String? error;

  /// Whether bytes landed on disk.
  bool get success => filePath != null;
}

/// Downloads a URL to a temp file under the app's own acceptance rule.
///
/// The transport is Phase 7's [HttpService], so redirects, the User-Agent and
/// the deadline are decided in one place. What this adds is the acquisition
/// half: probe, agree on a format, stream to disk, and leave a file the import
/// pipeline can take.
class ItemDownloadService {
  /// Downloads only what [acceptance] allows.
  ///
  /// [httpService] defaults to the app-wide service, resolved per call so a
  /// test override installed after construction still applies.
  /// [temporaryDirectory] defaults to the platform temp directory.
  ItemDownloadService({
    required this.acceptance,
    HttpService? httpService,
    Future<Directory> Function()? temporaryDirectory,
  }) : _httpService = httpService,
       _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  /// How many times one URL is attempted before the failure is reported.
  static const maxAttempts = 2;

  /// Deadline for the headers phase of the probe and the transfer.
  static const connectionTimeout = Duration(seconds: 120);

  /// What the app accepts.
  final DownloadAcceptance acceptance;

  final HttpService? _httpService;
  final Future<Directory> Function() _temporaryDirectory;

  HttpService get _http => _httpService ?? HttpService.instance;

  /// Downloads [url] to a temp file, reporting bytes through [onProgress].
  ///
  /// A transient transport error is retried once; anything else is reported
  /// as a failure rather than thrown, because a download is a user action and
  /// every way it ends is a thing to show.
  Future<ItemDownloadResult> download(
    String url, {
    void Function(DownloadProgress)? onProgress,
  }) async {
    try {
      final uri = Uri.parse(url);
      if (!uri.hasScheme || !uri.scheme.startsWith('http')) {
        return const ItemDownloadResult.failure('Invalid URL');
      }
      return await _withRetry(uri, onProgress: onProgress);
    } on Object catch (error) {
      CarinaLogger.error(
        'Could not download an item',
        channel: 'Download',
        error: error,
      );
      return ItemDownloadResult.failure('Download failed: $error');
    }
  }

  /// The temp file name a download of [url] is saved under.
  ///
  /// Stamped, so two downloads of one URL never collide, and truncated, since
  /// a catalogue that puts a whole title in the path produces a name longer
  /// than the 255 bytes a file system will take.
  static String extractFileName(String url, String extension) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    var name = p.basenameWithoutExtension(Uri.parse(url).path);
    if (name.isEmpty || name == '/') return '${stamp}_download$extension';
    if (name.length > 100) name = name.substring(0, 100);
    return '${stamp}_$name$extension';
  }

  Future<ItemDownloadResult> _withRetry(
    Uri uri, {
    void Function(DownloadProgress)? onProgress,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _attempt(uri, onProgress: onProgress);
      } on SocketException catch (error) {
        lastError = error;
      } on TimeoutException catch (error) {
        lastError = error;
      } on http.ClientException catch (error) {
        lastError = error;
      }

      if (attempt == maxAttempts) break;
      final delay = Duration(milliseconds: 500 * attempt);
      CarinaLogger.warning(
        'Transient download error on attempt $attempt/$maxAttempts. '
        'Retrying in ${delay.inMilliseconds}ms',
        channel: 'Download',
        error: lastError,
      );
      await Future<void>.delayed(delay);
    }

    CarinaLogger.warning(
      'Download failed after $maxAttempts attempts',
      channel: 'Download',
      error: lastError,
    );
    return ItemDownloadResult.failure('Download failed: $lastError');
  }

  Future<ItemDownloadResult> _attempt(
    Uri uri, {
    void Function(DownloadProgress)? onProgress,
  }) async {
    final probe = await _http.head(uri, timeout: connectionTimeout);
    if (probe.statusCode != 200) {
      return ItemDownloadResult.failure(
        'URL returned status ${probe.statusCode}',
      );
    }

    final extension =
        _extensionFromPath(uri) ??
        _extensionFromMimeType(probe.headers['content-type']);
    if (extension == null || !acceptance.extensions.contains(extension)) {
      return const ItemDownloadResult.failure('Unsupported file type');
    }

    final contentLength =
        int.tryParse(probe.headers['content-length'] ?? '0') ?? 0;
    return _http.getStreamed<ItemDownloadResult>(
      uri,
      timeout: connectionTimeout,
      handler: (response) async {
        if (response.statusCode != 200) {
          return ItemDownloadResult.failure(
            'Download failed: ${response.statusCode}',
          );
        }
        return _save(
          response,
          uri,
          extension,
          contentLength,
          onProgress: onProgress,
        );
      },
    );
  }

  Future<ItemDownloadResult> _save(
    http.StreamedResponse response,
    Uri uri,
    String extension,
    int contentLength, {
    void Function(DownloadProgress)? onProgress,
  }) async {
    final directory = await _temporaryDirectory();
    final file = File(
      p.join(directory.path, extractFileName(uri.toString(), extension)),
    );
    final sink = file.openWrite();
    var downloaded = 0;
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        downloaded += chunk.length;
        onProgress?.call(DownloadProgress(downloaded, contentLength));
      }
    } finally {
      await sink.close();
    }

    if (await file.length() == 0) {
      await file.delete();
      return const ItemDownloadResult.failure('Downloaded file is empty');
    }

    final validate = acceptance.validateBytes;
    if (validate != null) {
      final head = await file.openRead(0, 8).expand((bytes) => bytes).toList();
      if (!validate(extension, head)) {
        await file.delete();
        return ItemDownloadResult.failure('File is not a valid $extension');
      }
    }
    return ItemDownloadResult.success(file.path);
  }

  String? _extensionFromPath(Uri uri) {
    final extension = p.extension(uri.path).toLowerCase();
    return acceptance.extensions.contains(extension) ? extension : null;
  }

  String? _extensionFromMimeType(String? contentType) {
    final mime = contentType?.split(';').first.trim();
    return mime == null ? null : acceptance.mimeTypes[mime];
  }
}
