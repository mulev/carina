import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the logger hands the sink.
class _RecordingLogSink implements CarinaLogSink {
  final List<(CarinaLogLevel, String)> records = <(CarinaLogLevel, String)>[];

  @override
  void write(
    CarinaLogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => records.add((level, message));
}

void main() {
  late _RecordingLogSink sink;

  setUp(() {
    sink = _RecordingLogSink();
    CarinaLogger.sink = sink;
    CarinaLogger.debugModeOverride = false;
    CarinaLogger.disableTestMode();
  });

  tearDown(() {
    CarinaLogger.debugModeOverride = null;
    CarinaLogger.enableTestMode();
    CarinaLogger.sink = const NoOpCarinaLogSink();
  });

  testWidgets('the three utils seams hold together in one app', (tester) async {
    // Wired the way Phase 13's bootstrap will wire one: carina's resolver
    // picks the locale, carina's delegates keep the build alive for a locale
    // Flutter ships no strings for, and carina's logger reaches a sink the
    // app registered.
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('lb'),
        localeResolutionCallback: resolveLocale,
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          FallbackMaterialLocalizationsDelegate(),
          FallbackCupertinoLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: const <Locale>[
          Locale('en'),
          Locale('de'),
          Locale('lb'),
          Locale('mt'),
        ],
        home: Builder(
          builder: (context) {
            CarinaLogger.error(
              'render failed: https://x.test/v1?key=AIzaSySecret',
              channel: 'Collection',
            );
            return Text(MaterialLocalizations.of(context).cancelButtonLabel);
          },
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    // Resolution picked lb; the delegate borrowed German for it.
    expect(find.text('Abbrechen'), findsOneWidget);
    expect(sink.records, <(CarinaLogLevel, String)>[
      (
        CarinaLogLevel.error,
        '[Collection] render failed: https://x.test/v1?key=REDACTED',
      ),
    ]);
  });
}
