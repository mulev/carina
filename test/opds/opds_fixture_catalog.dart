import 'dart:convert';
import 'dart:io';

import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';
import 'package:carina/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Root of the recorded archive, relative to the package root — which is
/// `flutter test`'s working directory.
///
/// The manifest sits here; every recorded body sits in `bodies/` under it,
/// named by its manifest entry's `file`. Carina reads the archive off disk and
/// never through the asset bundle: the archive is not declared as an asset,
/// because a library package's assets ship into every consuming app, and
/// `.pubignore` keeps these recorded third-party bodies out of the published
/// archive entirely.
const String opdsFixtureRoot = 'test/fixtures/opds';

/// The archive file at [path], relative to [opdsFixtureRoot], as text.
String readFixtureString(String path) =>
    File('$opdsFixtureRoot/$path').readAsStringSync();

/// The lookup key for [url]: the recorded URL with its query parameters
/// sorted, applied to both sides of the lookup so a caller that builds
/// `?a=1&b=2` finds a recording of `?b=2&a=1`. The path is never normalised —
/// `/ebooks.opds/` and `/ebooks.opds` are different addresses on the catalog
/// that served them, and a fixture that quietly answered both would hide a
/// real defect.
String canonicalUrl(Uri url) {
  final pairs = <(String, String)>[
    for (final entry in url.queryParametersAll.entries)
      for (final value in entry.value) (entry.key, value),
  ]..sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
  final query = pairs
      .map((p) => '${Uri.encodeComponent(p.$1)}=${Uri.encodeComponent(p.$2)}')
      .join('&');
  return '${url.scheme.toLowerCase()}://${url.host.toLowerCase()}${url.path}'
      '${query.isEmpty ? '' : '?$query'}';
}

Map<String, dynamic> _manifest() =>
    jsonDecode(readFixtureString('manifest.json')) as Map<String, dynamic>;

String _bodyPathFor(String url) =>
    'bodies/${(_manifest()[url] as Map<String, dynamic>)['file']}';

/// The recorded response for [url], parsed. Straight off disk: the parser
/// takes a string, so a test about what a feed *says* needs no HTTP seam and
/// touches no network.
CatalogFeed recordedFeed(String url) => const OpdsFeedParser(
  dialect: GutenbergEntryDialect(),
).parse(readFixtureString(_bodyPathFor(url)), url);

/// The recorded body for [url], as text, straight off disk.
String recordedText(String url) => readFixtureString(_bodyPathFor(url));

/// Serves the recorded catalog responses to an [OpdsCatalogSource], and fails
/// the test when something asks for a response nobody recorded.
///
/// ```dart
/// final catalog = OpdsFixtureCatalog.install();
/// final feed = await catalog.source.fetch(
///   Uri.parse('https://www.gutenberg.org/ebooks.opds/'),
/// );
/// ```
class OpdsFixtureCatalog {
  OpdsFixtureCatalog._(this._answers, this.source);

  final Map<String, ({String file, int status, String contentType})> _answers;

  final List<Uri> _misses = [];

  /// Every address the source asked for, in the order it asked. A request
  /// budget is a claim about what left the process, so it is counted here and
  /// not inferred from what came back.
  final List<String> requestedUrls = [];

  /// The source under test, wired to the archive through a [MockClient].
  final OpdsCatalogSource source;

  /// Installs a fixture-backed source reading feeds with [dialects].
  static OpdsFixtureCatalog install({
    Map<String, OpdsEntryDialect> dialects = OpdsCatalogSource.defaultDialects,
  }) {
    final answers = {
      for (final MapEntry(key: url, value: raw) in _manifest().entries)
        canonicalUrl(Uri.parse(url)): (
          file: 'bodies/${(raw as Map<String, dynamic>)['file']}',
          status: raw['status'] as int,
          contentType: raw['contentType'] as String,
        ),
    };

    late final OpdsFixtureCatalog catalog;
    final http = HttpService(
      userAgent: 'CarinaTest/1.0 (+https://example.test/)',
      httpClient: MockClient((request) => catalog._answer(request)),
    );
    catalog = OpdsFixtureCatalog._(
      answers,
      OpdsCatalogSource(http: http, dialects: dialects),
    );

    // Tear-downs run last-registered-first, so the miss report fires while the
    // test is still legible.
    addTearDown(catalog.failOnMisses);
    return catalog;
  }

  Future<http.Response> _answer(http.Request request) async {
    requestedUrls.add(request.url.toString());
    final answer = _answers[canonicalUrl(request.url)];
    if (answer == null) {
      _misses.add(request.url);
      // 599 is not a status any catalog sends, so a miss can never be mistaken
      // for a recorded failure the way a synthetic 404 could.
      return http.Response(
        'OpdsFixtureCatalog has no recorded response for ${request.url}',
        599,
      );
    }
    return http.Response.bytes(
      File('$opdsFixtureRoot/${answer.file}').readAsBytesSync(),
      answer.status,
      headers: {'content-type': answer.contentType},
    );
  }

  /// Fails the test naming every URL nobody recorded.
  ///
  /// [install] registers this as a tear-down, where a throw cannot be
  /// swallowed by the source under test.
  void failOnMisses() {
    if (_misses.isEmpty) return;
    final missed = List<Uri>.of(_misses);
    _misses.clear();
    fail(
      'OpdsFixtureCatalog has no recorded response for:\n'
      '${missed.map((url) => '  $url').join('\n')}',
    );
  }
}

/// A dialect that reads nothing, so a source holding it must fall through to
/// the next one. Stands for a record naming a dialect this body is not written
/// in — the two shipped dialects both read any well-formed Atom, so a record
/// being wrong is otherwise not observable.
class UnreadableDialect implements OpdsEntryDialect {
  /// Fails on every reading.
  const UnreadableDialect();

  @override
  ({String title, String? languageCode}) readTitle(String rawTitle) =>
      throw const FormatException('unreadable');

  @override
  ({String? author, bool contentIsAuthor}) readAuthor({
    required String? authorName,
    required String? content,
  }) => throw const FormatException('unreadable');

  @override
  ({String? lead, String? details}) splitDescription(String markup) =>
      throw const FormatException('unreadable');
}
