import 'package:carina/carina.dart';
import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';

import 'carina.g.dart';
import 'garden.dart';
import 'l10n/app_localizations.dart';
import 'plant.dart';

/// What the subsystems-off entrypoint hands carina.
///
/// Named so `test/app_config_test.dart` can read it without building the app.
final CarinaConfig minimalConfig = CarinaConfig(
  appId: carinaAppId,
  appName: '$carinaAppName (minimal)',
  shakeChannelName: carinaShakeChannel,
  slots: CarinaSlots(home: (context) => const MinimalCollectionScreen()),
  localizationsDelegates: [
    const FallbackMaterialLocalizationsDelegate(),
    const FallbackCupertinoLocalizationsDelegate(),
    ...CarinaLocalizations.localizationsDelegates,
    ...AppLocalizations.localizationsDelegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
);

/// The subsystems-off entrypoint, and the second measurement point of
/// `test/opt_in_cost_test.dart`.
///
/// Nothing here registers monetization, guidance, the catalog, the viewer, the
/// item store or the debug overlay, and nothing here imports their libraries.
/// Same package, same `pubspec.yaml`, same engine, same assets as
/// `lib/main.dart` — the only difference is which subsystems the app named, so
/// the measured delta isolates Dart tree-shaking and nothing else. Two
/// separate apps would also differ in dependency resolution, and the number
/// would stop meaning what it claims.
///
/// Built with:
///
///     flutter build apk --release --flavor prod \
///       --target-platform=android-arm64 --analyze-size \
///       --target=lib/main_minimal.dart
void main() => runCarina(minimalConfig);

/// The same garden on carina's always-on collection surface, with none of the
/// opt-in chrome `PlantCollectionScreen` reaches for.
class MinimalCollectionScreen extends StatelessWidget {
  /// Shows [sampleGarden] with no store behind it.
  const MinimalCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final garden = Garden(sampleGarden);
    return Scaffold(
      appBar: CarinaAppBar(title: AppLocalizations.of(context)!.appTitle),
      body: CollectionGrid<Plant>(
        items: garden.byThirst(),
        onOpen: (_) {},
        actions: garden.actionsFor,
      ),
    );
  }
}
