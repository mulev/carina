import 'dart:async';

import 'package:carina_shots/carina_shots.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/stub_app.dart';

/// Three shots on one profile, one of them the app's alone.
const _contract = '''
{"profiles": {"iphone": {"platform": "ios", "match": "iPhone"},
              "ipad":   {"platform": "ios", "match": "iPad"}},
 "shots": {"S01": {"slug": "collection-grid", "state": "Grid",
                   "devices": ["iphone"], "theme": "light"},
           "S02": {"slug": "search-open", "state": "Search",
                   "devices": ["iphone"], "theme": "light"},
           "S03": {"slug": "detail", "state": "One item",
                   "devices": ["iphone"], "theme": "light"},
           "S04": {"slug": "spread", "state": "Spread",
                   "devices": ["ipad"], "theme": "light"}}}
''';

/// The whole harness over a two-screen app: the real contract, the real
/// scene selection, the real locale sweep, the real guards and the real
/// handshake — with the host answered in process instead of by a device.
void main() {
  testWidgets('three shots in two locales, in contract order', (tester) async {
    final catalog = ShotCatalog.parse(_contract);
    final locale = ValueNotifier<Locale>(const Locale('en'));
    addTearDown(locale.dispose);

    // The host half: a real ShotCaptureHost, polled and answered the way the
    // driver does, so the protocol is exercised rather than stubbed out.
    final host = ShotCaptureHost(
      device: 'iphone',
      register: (method, handler) {},
    );
    final photographed = <String>[];
    Future<void> photograph({
      required String locale,
      required String shot,
    }) async {
      final pending = host.capture(locale: locale, shot: shot);
      final poll = host.poll();
      expect(poll[shotStateKey], shotCaptureState);
      photographed.add(
        '${poll[shotLocaleKey]}/${poll[shotDeviceKey]}/${poll[shotIdKey]}',
      );
      host.reportCaptured();
      await pending;
    }

    final opened = <String>[];
    final scenes = [
      // Out of contract order on purpose: the selection sorts them.
      ShotScene<String>(
        id: 'S02',
        arrange: (tester, fixture) async {
          // Never awaited: Navigator.push completes when the route is
          // popped, which the harness does after the capture.
          unawaited(
            tester
                .state<NavigatorState>(find.byType(Navigator).first)
                .push(
                  PageRouteBuilder<void>(
                    pageBuilder: (context, animation, secondary) =>
                        const Directionality(
                          textDirection: TextDirection.ltr,
                          child: Center(child: Text('search')),
                        ),
                  ),
                ),
          );
          await tester.pumpAndSettle();
          opened.add('S02');
        },
        restore: (tester) async {},
      ),
      ShotScene<String>(
        id: 'S01',
        arrange: (tester, fixture) async => opened.add('S01'),
        restore: (tester) async {},
      ),
      // Deliberately last here, first nowhere: the selection sorts by id.
      ShotScene<String>(
        id: 'S03',
        arrange: (tester, fixture) async => opened.add('S03'),
        restore: (tester) async {},
      ),
    ];

    Map<String, dynamic>? report;
    await runShotCapture<String>(
      tester: tester,
      device: 'iphone',
      scenes: scenesForDevice(scenes, catalog, 'iphone'),
      locales: resolveCaptureLocales(
        'all',
        supported: const [Locale('en'), Locale('de')],
      ),
      fixture: 'demo',
      pumpApp: (tester) => tester.pumpWidget(
        ValueListenableBuilder<Locale>(
          valueListenable: locale,
          builder: (context, value, child) => StubApp(
            locale: value,
            supportedLocales: const [Locale('en'), Locale('de')],
            home: const Center(child: Text('A quiet shelf')),
          ),
        ),
      ),
      applyLocale: (value) => locale.value = value,
      report: (data) => report = data,
      guards: [
        ShotGuards.noVisiblePrice(),
        ShotGuards.noVisibleText(['internal']),
      ],
      captureHost: photograph,
    );
    expect(photographed, [
      'en/iphone/S01',
      'en/iphone/S02',
      'en/iphone/S03',
      'de/iphone/S01',
      'de/iphone/S02',
      'de/iphone/S03',
    ]);
    expect(opened, ['S01', 'S02', 'S03', 'S01', 'S02', 'S03']);
    expect(report, {
      'carina_shots': {
        'device': 'iphone',
        'locales': ['en', 'de'],
        'shots': photographed,
      },
    });
  });
}
