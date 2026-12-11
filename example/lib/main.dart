import 'package:carina/carina.dart';
import 'package:carina/debug.dart';
import 'package:carina/l10n.dart';
import 'package:carina/monetization.dart';
import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:carina_iap/carina_iap.dart';

import 'carina.g.dart';
import 'collection_screen.dart';
import 'garden.dart';
import 'guidance_lessons.dart';
import 'l10n/app_localizations.dart';
import 'plant.dart';
import 'plant_store.dart';

/// What this app sells, and the rule that decides who has it.
///
/// `MonetizationStrategy.none` would ship an app that charges for nothing;
/// `lifetimeUnlock` with one product id is the smallest configuration that
/// actually sells something. Replace the product id with the one your store
/// listing carries, pass your own `entitlement:` rule when "is this user
/// entitled" is more than "did they buy it", and pass whatever `PurchaseStore`
/// your store needs — `carina_iap`'s covers Apple's and Google's.
final appMonetization = Monetization.fromConfig(
  const MonetizationConfig(
    strategy: MonetizationStrategy.lifetimeUnlock,
    productIds: {'dev.madbunnies.carinaexample.unlock'},
  ),
  store: InAppPurchaseStore(),
);

/// The shelf this app shows, seeded with [sampleGarden] and persisted once
/// the store registration below has opened the database.
final Garden appGarden = Garden(sampleGarden, store: () => plantStore);

/// What Carina Garden hands carina at boot.
///
/// Everything carina needs is in this one value: who the app is, what its
/// first screen is, and which subsystems come up before the first frame. A
/// subsystem this app did not ask for is not imported here, so it is not
/// linked in — `lib/main_minimal.dart` is the same app with none of them, and
/// `test/opt_in_cost_test.dart` measures the difference.
final CarinaConfig appConfig = CarinaConfig(
  appId: carinaAppId,
  appName: carinaAppName,
  // carina.yaml's channel_prefix is not this app's application_id-derived
  // default, so the channel is named rather than derived. Passing it is what
  // keeps the Dart side and a future native registration on one name.
  shakeChannelName: carinaShakeChannel,
  slots: CarinaSlots(
    home: (context) => PlantCollectionScreen(garden: appGarden),
    guidanceOverlay: appGuidanceOverlay,
  ),
  localizationsDelegates: [
    const FallbackMaterialLocalizationsDelegate(),
    const FallbackCupertinoLocalizationsDelegate(),
    ...CarinaLocalizations.localizationsDelegates,
    ...AppLocalizations.localizationsDelegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  services: [
    CarinaRegistration(
      id: 'monetization',
      apply: appMonetization.initialize,
      rollback: appMonetization.dispose,
    ),
    CarinaRegistration(
      id: 'plant_store',
      apply: openPlantStore,
      rollback: closePlantStore,
    ),
  ],
  onReady: appGarden.load,
  debugActions: (context) => CarinaDebugActions.builtIn,
);

/// Boots Carina Garden.
void main() {
  // The catalog and OPDS facets make outbound requests; carina.yaml declares
  // the User-Agent they are signed with.
  HttpService.configure(userAgent: carinaUserAgent);
  runCarina(appConfig);
}
