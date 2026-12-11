import 'package:flutter/widgets.dart';

import '../debug/debug_overlay.dart';
import '../design_system/theme/theme_overrides.dart';
import 'carina_registry.dart';
import 'carina_slots.dart';
import 'carina_startup_migrations.dart';
import 'carina_widgets_binding.dart';

/// Everything an app hands carina at boot.
///
/// Tier 1 of the override model: config → theme tokens → service registry →
/// UI slots → opt out. Which subsystems are on is expressed by what the app
/// supplies, never by a flag set: a null slot and an absent registration are
/// the opt-out, so a subsystem an app never names is never linked into its
/// binary.
final class CarinaConfig {
  /// Declares an app's boot surface. Only [appId], [appName] and [slots] are
  /// required; everything else defaults to "that subsystem is off".
  const CarinaConfig({
    required this.appId,
    required this.appName,
    required this.slots,
    this.shakeChannelName,
    this.themeOverrides,
    this.supportedLocales,
    this.localizationsDelegates,
    this.services = const [],
    this.migrations = const [],
    this.debugActions,
    this.debugTriggers,
    this.createBinding,
    this.onReady,
    this.onResumed,
    this.onDispose,
    this.lockOrientation = true,
    this.splashMinimumDuration = const Duration(seconds: 2),
  });

  /// Reverse-DNS application id, e.g. `dev.madbunnies.fablum`. Identity only —
  /// carina derives no behaviour from it beyond [shakeChannel].
  final String appId;

  /// Human-readable name, used as `MaterialApp.title`.
  final String appName;

  /// The widgets carina's shell mounts. Tier 4.
  final CarinaSlots slots;

  /// Native `EventChannel` the debug overlay listens on for shake events, or
  /// null for the name derived in [shakeChannel].
  final String? shakeChannelName;

  /// The channel name the debug overlay subscribes to: [shakeChannelName] when
  /// the app named one, `<appId>/shake` otherwise, which is what both donor
  /// apps register natively.
  String get shakeChannel => shakeChannelName ?? '$appId/shake';

  /// Tier 2: the design-system tokens an app replaces. Null keeps carina's.
  final CarinaThemeOverrides? themeOverrides;

  /// Locale set. Null takes `CarinaLocalizations.supportedLocales`; an app with
  /// its own ARBs passes the union.
  final List<Locale>? supportedLocales;

  /// Delegates for the shell's `Localizations`. Null registers carina's own,
  /// behind the `lb`/`mt` fallbacks its locale set needs.
  final List<LocalizationsDelegate<dynamic>>? localizationsDelegates;

  /// Subsystems to bring up before the first frame, in order. Tier 3. A
  /// failure takes down only its own registration, unless that one is marked
  /// `isRequired`, which stops the launch.
  final List<CarinaRegistration> services;

  /// One-time data migrations, in order, run after the splash clears.
  final List<CarinaMigration> migrations;

  /// Debug-overlay entries, built lazily so they can capture a
  /// [BuildContext]. Null leaves the overlay unmounted even in a debug build.
  final List<CarinaDebugAction> Function(BuildContext context)? debugActions;

  /// Extra streams that toggle the debug overlay's badge, built lazily so an
  /// app pays for its sensor plugin only in the debug build that mounts the
  /// overlay. The shell always listens on [shakeChannel] as well, and one
  /// 500 ms debounce is shared across every source. Read only when
  /// [debugActions] is non-null — without actions there is no overlay to
  /// toggle. See `carinaShakeTrigger` for an accelerometer source.
  final List<Stream<void>> Function()? debugTriggers;

  /// Installs an app's own [CarinaWidgetsBinding] subclass. Null boots
  /// carina's own — and nothing at all when a binding already exists.
  final CarinaWidgetsBinding Function()? createBinding;

  /// App work that must finish before the splash clears — opening a database,
  /// seeding defaults, initialising purchase state.
  final Future<void> Function()? onReady;

  /// Called on every `AppLifecycleState.resumed`. Both donor apps rescan their
  /// documents folder here.
  final Future<void> Function()? onResumed;

  /// Unhooks whatever the app bound for the life of the running shell — a
  /// listener it added in [onReady], a timer, a platform binding. Carina's
  /// shell calls it as it is torn down, before unhooking its own listeners,
  /// so the callback still finds everything it bound against standing. Null
  /// for an app with nothing to unbind.
  final VoidCallback? onDispose;

  /// Whether `runCarina` installs the window orientation lock.
  final bool lockOrientation;

  /// Floor on how long the splash stays up, so a fast cold start does not
  /// flash.
  final Duration splashMinimumDuration;
}
