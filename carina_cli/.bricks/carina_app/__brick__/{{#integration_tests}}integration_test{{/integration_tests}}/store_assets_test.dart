// A full `--locales all` run is every locale the app ships times every shot
// on one device, so the ceiling is hours rather than minutes.
@Timeout(Duration(hours: 8))
library;

import 'package:carina/carina.dart';
import 'package:carina/services.dart';
import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:{{{app_name}}}/collection_screen.dart';
import 'package:{{{app_name}}}/l10n/app_localizations.dart';
import 'package:{{{app_name}}}/main.dart';

/// Every scene this app photographs, one per shot id in
/// `integration_test/store_assets/shots.json`.
///
/// A scene puts the screen into the state its shot shows and leaves it the
/// way it found it. Routes it pushes are popped by the harness.
final List<ShotScene<void>> appShotScenes = [
  ShotScene<void>(
    id: 'S01',
    arrange: (tester, fixture) async {
      await tester.pumpAndSettle();
      expect(find.byType({{{item_label}}}CollectionScreen), findsOneWidget);
    },
    restore: (tester) async {},
  ),
];

/// The text no store screenshot of this app may carry: a source name, a test
/// account, a build tag. Carina ships none — this list is yours.
const List<String> appBannedText = [];

// Set by `carina shots`, which is the only sane way to run this entrypoint.
const String _device = String.fromEnvironment('CARINA_SHOT_DEVICE');
const String _locales = String.fromEnvironment(
  'CARINA_SHOT_LOCALES',
  defaultValue: 'all',
);
const String _shots = String.fromEnvironment('CARINA_SHOT_SHOTS');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store assets', (tester) async {
    final catalog = await loadShotCatalog();

    await runShotCapture<void>(
      tester: tester,
      device: _device,
      scenes: scenesForDevice(appShotScenes, catalog, _device, only: _shots),
      locales: resolveCaptureLocales(
        _locales,
        supported: AppLocalizations.supportedLocales,
      ),
      fixture: null,
      pumpApp: (tester) => tester.pumpWidget(CarinaApp(config: appConfig)),
      applyLocale: LocaleNotifier.instance.setLocale,
      report: (data) => binding.reportData = data,
      guards: [
        ShotGuards.noVisiblePrice(),
        ShotGuards.noVisibleText(appBannedText),
      ],
    );
  });
}
