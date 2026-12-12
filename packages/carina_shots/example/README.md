# carina_shots example

An app writes two entrypoints and lets `carina shots` run them. Both are taken
from carina's reference app, trimmed to one scene.

`integration_test/store_assets_test.dart` runs on the device:

```dart
import 'package:carina/carina.dart';
import 'package:carina/services.dart';
import 'package:carina_shots/carina_shots.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Your app's own config and localizations.
import 'package:my_app/l10n/app_localizations.dart';
import 'package:my_app/main.dart';

final List<ShotScene<void>> scenes = [
  ShotScene<void>(
    id: 'S01',
    arrange: (tester, fixture) async => tester.pumpAndSettle(),
    restore: (tester) async {},
  ),
];

// Set by `carina shots`.
const _device = String.fromEnvironment('CARINA_SHOT_DEVICE');
const _locales = String.fromEnvironment(
  'CARINA_SHOT_LOCALES',
  defaultValue: 'all',
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store assets', (tester) async {
    final catalog = await loadShotCatalog();

    await runShotCapture<void>(
      tester: tester,
      device: _device,
      scenes: scenesForDevice(scenes, catalog, _device),
      locales: resolveCaptureLocales(
        _locales,
        supported: AppLocalizations.supportedLocales,
      ),
      fixture: null,
      pumpApp: (tester) => tester.pumpWidget(CarinaApp(config: appConfig)),
      applyLocale: LocaleNotifier.instance.setLocale,
      report: (data) => binding.reportData = data,
      guards: [ShotGuards.noVisiblePrice()],
    );
  });
}
```

`test_driver/store_assets_driver.dart` runs on the host and takes the
pictures. It imports `host.dart`, which keeps `flutter_test` out of a program
compiled for the Dart VM:

```dart
import 'dart:async';
import 'dart:io';

import 'package:carina_shots/host.dart';
import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final env = Platform.environment;
  final driver = await FlutterDriver.connect();
  unawaited(
    serveShotCaptures(
      callExtension: (method, args) async =>
          (await driver.serviceClient.callServiceExtension(
            method,
            isolateId: driver.appIsolate.id,
            args: args,
          )).json!,
      device: env['CARINA_SHOT_DEVICE']!,
      platform: env['CARINA_SHOT_PLATFORM']!,
      udid: env['CARINA_SHOT_UDID']!,
    ),
  );
  await integrationDriver(driver: driver);
}
```

Then, from the app's root:

```sh
carina shots --locales en,de,fr
```

The shot list itself, `integration_test/store_assets/shots.json`, and the
fixture format are described in
[`store-assets.md`](https://github.com/mulev/carina/blob/main/docs/04-development/store-assets.md).
