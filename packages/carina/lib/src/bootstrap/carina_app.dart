import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../debug/debug_overlay.dart';
import '../design_system/theme/carina_theme.dart';
import '../design_system/theme/theme_overrides.dart';
import '../observability/observability.dart';
import '../services/locale_notifier.dart';
import '../services/theme_mode_notifier.dart';
import '../utils/carina_logger.dart';
import '../utils/fallback_material_localizations.dart';
import '../utils/locale_resolver.dart';
import 'carina_config.dart';
import 'carina_startup_migrations.dart';
import 'shake_channel.dart';

/// The delegates the shell registers when the app names none.
///
/// The two fallbacks come first because `Localizations` keeps the first
/// delegate it meets per type: they claim `lb` and `mt`, which
/// `flutter_localizations` ships no Material strings for, and carina's own
/// locale set includes both.
const List<LocalizationsDelegate<dynamic>> _defaultDelegates = [
  FallbackMaterialLocalizationsDelegate(),
  FallbackCupertinoLocalizationsDelegate(),
  ...CarinaLocalizations.localizationsDelegates,
];

/// The running app: theme, locale, the splash gate, the slots and the debug
/// overlay. `runCarina` mounts it; a test or a screenshot harness can mount it
/// directly.
class CarinaApp extends StatefulWidget {
  /// Mounts the shell described by [config].
  const CarinaApp({required this.config, super.key, this.startupTrace});

  /// What the app handed carina at boot.
  final CarinaConfig config;

  /// Stopped when the splash clears. Null in tests and screenshot harnesses.
  final PerformanceTrace? startupTrace;

  @override
  State<CarinaApp> createState() => _CarinaAppState();
}

class _CarinaAppState extends State<CarinaApp> with WidgetsBindingObserver {
  bool _showSplash = true;

  /// Built once, not per build: the overlay subscribes in its own `initState`,
  /// and a fresh broadcast stream on every rebuild would allocate a platform
  /// subscription nobody reads.
  List<Stream<void>>? _debugTriggers;

  @override
  void initState() {
    super.initState();
    final config = widget.config;
    WidgetsBinding.instance.addObserver(this);
    ThemeModeNotifier.instance
      ..addListener(_rebuild)
      ..initialize().ignore();
    LocaleNotifier.instance.addListener(_rebuild);

    if (kDebugMode && config.debugActions != null) {
      _debugTriggers = [
        shakeChannelStream(config.shakeChannel),
        ...?config.debugTriggers?.call(),
      ];
    }

    final floor = Future<void>.delayed(config.splashMinimumDuration);
    final ready = Future<void>(() async {
      try {
        await config.onReady?.call();
      } on Object catch (error, stack) {
        // The splash must clear whatever onReady did. An app whose database
        // failed to open still has to reach a screen that can say so, and
        // leaving the user on a splash forever reports nothing to anyone.
        CarinaLogger.error(
          'onReady failed; starting anyway',
          channel: 'BOOTSTRAP',
          error: error,
          stackTrace: stack,
        );
        Observability.crashReporter.recordError(error, stack).ignore();
      }
    });
    unawaited(Future.wait([floor, ready]).then(_onStartupSettled));
  }

  void _onStartupSettled(List<void> _) {
    widget.startupTrace?.stop();
    if (!mounted) return;
    setState(() => _showSplash = false);
    // After the splash clears and after the first frame: these passes are
    // CPU-heavy and must not compete with the frames the user is watching.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        CarinaStartupMigrations(
          migrations: widget.config.migrations,
          onError: (id, error, stack) => Observability.crashReporter
              .recordError(error, stack, fatal: false)
              .ignore(),
        ).runPending(),
      );
    });
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.config.onResumed?.call() ?? Future<void>.value());
    }
  }

  @override
  void dispose() {
    // The host first, while the shell it bound against is still whole: its
    // callback unhooks listeners, timers and bindings that reach carina's own
    // singletons. Carina's unhooks below depend on nothing the host does.
    widget.config.onDispose?.call();
    LocaleNotifier.instance.removeListener(_rebuild);
    ThemeModeNotifier.instance.removeListener(_rebuild);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final overrides = config.themeOverrides ?? CarinaThemeOverrides.none;
    return MaterialApp(
      title: config.appName,
      debugShowCheckedModeBanner: false,
      locale: LocaleNotifier.instance.locale,
      theme: CarinaTheme.light(overrides: overrides),
      darkTheme: CarinaTheme.dark(overrides: overrides),
      themeMode: ThemeModeNotifier.instance.mode,
      localizationsDelegates:
          config.localizationsDelegates ?? _defaultDelegates,
      supportedLocales:
          config.supportedLocales ?? CarinaLocalizations.supportedLocales,
      localeResolutionCallback: resolveLocale,
      home: Builder(builder: _buildHome),
    );
  }

  /// Splash-or-home, wrapped by guidance, then by the debug overlay. Innermost
  /// first: guidance decorates the content, the overlay decorates everything.
  ///
  /// Guidance is mounted only past the splash. A lesson points at a control on
  /// the app's own screen, and offering one while the splash is up asks the
  /// renderer to anchor against a widget tree that does not exist yet — which
  /// `GuidanceHost` reports as an anchor-wiring defect, because from where it
  /// stands that is what it looks like.
  Widget _buildHome(BuildContext context) {
    final config = widget.config;
    if (_showSplash) {
      return _withDebugOverlay(context, config.slots.splash(context));
    }
    final home = config.slots.home(context);
    return _withDebugOverlay(
      context,
      config.slots.guidanceOverlay?.call(context, home) ?? home,
    );
  }

  Widget _withDebugOverlay(BuildContext context, Widget child) {
    final actions = widget.config.debugActions;
    final triggers = _debugTriggers;
    if (actions == null || triggers == null) return child;
    return CarinaDebugOverlay(
      actions: actions(context),
      triggers: triggers,
      child: child,
    );
  }
}
