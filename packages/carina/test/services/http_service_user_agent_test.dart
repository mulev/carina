import 'dart:io';

import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/1.0 (+https://example.test/)';

/// The version `pubspec.yaml` declares — carina's only copy of it.
///
/// `flutter test` runs with the package root as its working directory, so the
/// file is right here.
String _pubspecVersion() => File('pubspec.yaml')
    .readAsLinesSync()
    .firstWhere((line) => line.startsWith('version:'))
    .split(':')[1]
    .trim();

/// Records what the logger forwarded, so the unconfigured warning is checkable.
class _RecordingLogSink implements CarinaLogSink {
  final messages = <String>[];

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => messages.add('$level $message');
}

void main() {
  tearDown(HttpService.resetForTesting);

  group('User-Agent names the app and carries a contact address', () {
    late List<http.BaseRequest> requests;
    late HttpService service;

    setUpAll(CarinaLogger.enableTestMode);
    tearDownAll(CarinaLogger.disableTestMode);

    setUp(() {
      requests = <http.BaseRequest>[];
      service = HttpService(
        userAgent: _testUserAgent,
        httpClient: MockClient.streaming((request, _) async {
          requests.add(request);
          return http.StreamedResponse(const Stream.empty(), 200);
        }),
      );
    });

    String sentUserAgent() => requests.first.headers['User-Agent']!;

    test('get sends it', () async {
      await service.get(Uri.parse('http://example.com/feed'));

      expect(sentUserAgent(), _testUserAgent);
    });

    test('head sends it', () async {
      await service.head(Uri.parse('http://example.com/book.epub'));

      expect(sentUserAgent(), _testUserAgent);
    });

    test('getStreamed sends it', () async {
      await service.getStreamed<void>(
        Uri.parse('http://example.com/book.epub'),
        handler: (response) => response.stream.drain<void>(),
      );

      expect(sentUserAgent(), _testUserAgent);
    });

    test('configure replaces the placeholder on every verb', () async {
      HttpService.configure(
        userAgent: _testUserAgent,
        httpClient: MockClient.streaming((request, _) async {
          requests.add(request);
          return http.StreamedResponse(const Stream.empty(), 200);
        }),
      );

      await HttpService.instance.get(Uri.parse('http://example.com/feed'));
      await HttpService.instance.head(Uri.parse('http://example.com/book'));
      await HttpService.instance.getStreamed<void>(
        Uri.parse('http://example.com/book'),
        handler: (response) => response.stream.drain<void>(),
      );

      expect(requests, hasLength(3));
      for (final request in requests) {
        expect(request.headers['User-Agent'], _testUserAgent);
        expect(
          request.headers['User-Agent'],
          isNot(HttpService.defaultUserAgent),
        );
      }
    });
  });

  group('an app that never configured one', () {
    late _RecordingLogSink sink;

    setUp(() {
      sink = _RecordingLogSink();
      CarinaLogger.sink = sink;
      // Forwarding is off in debug and in test mode, and the warning is the
      // thing under test.
      CarinaLogger.debugModeOverride = false;
      CarinaLogger.disableTestMode();
    });

    tearDown(() {
      CarinaLogger.debugModeOverride = null;
      CarinaLogger.enableTestMode();
      CarinaLogger.sink = const NoOpCarinaLogSink();
    });

    test('is warned once, and sends carina\'s placeholder', () {
      expect(HttpService.instance.userAgent, HttpService.defaultUserAgent);
      expect(
        sink.messages.single,
        allOf(
          contains('CarinaLogLevel.warning'),
          contains('HttpService.configure()'),
          contains(HttpService.defaultUserAgent),
        ),
      );

      // Lazily built once: a second read neither rebuilds nor re-warns.
      expect(HttpService.instance.userAgent, HttpService.defaultUserAgent);
      expect(sink.messages, hasLength(1));
    });
  });

  group('the placeholder', () {
    test('pins no copy of the version pubspec.yaml declares', () {
      final version = _pubspecVersion();

      expect(HttpService.defaultUserAgent, isNot(contains(version)));

      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => file.readAsStringSync().contains(version))
          .map((file) => file.path)
          .toList();
      expect(
        offenders,
        isEmpty,
        reason:
            'pubspec.yaml declares carina\'s version and nothing else may '
            'repeat it: a second copy drifts at the next release, which is '
            'why Phase 1 deleted the carinaVersion constant.',
      );
    });
  });
}
