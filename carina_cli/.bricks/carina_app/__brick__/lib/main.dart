import 'package:carina/carina.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
{{#monetization}}import 'package:carina/monetization.dart';
{{/monetization}}{{#debug_overlay}}import 'package:carina/debug.dart';
{{/debug_overlay}}
import 'collection_screen.dart';
{{#guidance}}import 'guidance_lessons.dart';
{{/guidance}}import 'l10n/app_localizations.dart';
{{#store}}import '{{{item_noun}}}_store.dart';
{{/store}}
{{#monetization}}/// What this app sells, and the rule that decides who has it.
///
/// `MonetizationStrategy.none` would ship an app that charges for nothing;
/// `lifetimeUnlock` with one product id is the smallest configuration that
/// actually sells something. Replace the product id with the one your store
/// listing carries, and pass your own `entitlement:` rule when "is this user
/// entitled" is more than "did they buy it".
final appMonetization = Monetization.fromConfig(
  const MonetizationConfig(
    strategy: MonetizationStrategy.lifetimeUnlock,
    productIds: {'{{{bundle_id}}}.unlock'},
  ),
);

{{/monetization}}/// Boots {{{display_name}}}.
///
/// Everything carina needs is in this one call: who the app is, what its first
/// screen is, and which subsystems come up before the first frame. A subsystem
/// this app did not ask for is not imported here, so it is not linked in.
void main() => runCarina(
  CarinaConfig(
    appId: '{{{bundle_id}}}',
    appName: '{{{display_name}}}',
    slots: CarinaSlots(
      home: (context) => const {{{item_label}}}CollectionScreen(),
{{#guidance}}      guidanceOverlay: appGuidanceOverlay,
{{/guidance}}    ),
    localizationsDelegates: [
      const FallbackMaterialLocalizationsDelegate(),
      const FallbackCupertinoLocalizationsDelegate(),
      ...CarinaLocalizations.localizationsDelegates,
      ...AppLocalizations.localizationsDelegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
{{#has_services}}    services: [
{{#monetization}}      CarinaRegistration(
        id: 'monetization',
        apply: appMonetization.initialize,
        rollback: appMonetization.dispose,
      ),
{{/monetization}}{{#store}}      CarinaRegistration(
        id: '{{{item_noun}}}_store',
        apply: open{{{item_label}}}Store,
        rollback: close{{{item_label}}}Store,
      ),
{{/store}}    ],
{{/has_services}}{{#debug_overlay}}    debugActions: (context) => CarinaDebugActions.builtIn,
{{/debug_overlay}}  ),
);
