import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

import '../utils/carina_logger.dart';

/// Why [ConnectivityService] believes what it believes.
///
/// [noNetwork] is a platform fact and is published immediately. [unreachable]
/// is a measurement taken from this app's own uid, so it requires corroboration
/// before it is published as an outage.
enum _Reachability { online, noNetwork, unreachable }

/// Publishes this device's internet reachability, judged only while the app is
/// in the foreground.
///
/// Combines network connectivity detection from [connectivity_plus] with
/// reachability checks from [internet_connection_checker_plus].
///
/// Usage:
/// ```dart
/// // About to send a request?
/// if (ConnectivityService.instance.canUseNetwork) { ... }
///
/// // Reporting the device's state?
/// final isOnline = ConnectivityService.instance.isOnline;
///
/// // Listen to connectivity changes
/// ConnectivityService.instance.connectivityStream.listen((isOnline) {
///   print('Online: $isOnline');
/// });
/// ```
class ConnectivityService {
  ConnectivityService._({
    Future<List<ConnectivityResult>> Function()? checkConnectivity,
    Stream<List<ConnectivityResult>> Function()? connectivityChanges,
    Future<bool> Function()? hasInternetAccess,
    Stream<InternetStatus> Function()? statusChanges,
    bool Function()? isForeground,
    AppLifecycleListener? Function(VoidCallback onResume, VoidCallback onPause)?
    createLifecycleListener,
  }) : _checkConnectivityResults =
           checkConnectivity ?? Connectivity().checkConnectivity,
       _connectivityChanges =
           connectivityChanges ??
           (() => Connectivity().onConnectivityChanged), // coverage:ignore-line
       _hasInternetAccess = hasInternetAccess ?? _defaultHasInternetAccess,
       _statusChanges =
           statusChanges ??
           (() => _probe.onStatusChange), // coverage:ignore-line
       _isForeground = isForeground ?? _defaultIsForeground,
       _createLifecycleListener =
           createLifecycleListener ?? _defaultLifecycleListener;

  /// A service on injected seams, for tests.
  ///
  /// [isForeground] is required: a plain `test()` body has no initialized
  /// [WidgetsBinding], so a defaulted predicate would throw the first time a
  /// listener fired, far from its cause.
  @visibleForTesting
  factory ConnectivityService.forTesting({
    required Future<List<ConnectivityResult>> Function() checkConnectivity,
    required Stream<List<ConnectivityResult>> Function() connectivityChanges,
    required Future<bool> Function() hasInternetAccess,
    required Stream<InternetStatus> Function() statusChanges,
    required bool Function() isForeground,
    AppLifecycleListener? Function(VoidCallback onResume, VoidCallback onPause)
        createLifecycleListener =
        _noLifecycleListener,
  }) => ConnectivityService._(
    checkConnectivity: checkConnectivity,
    connectivityChanges: connectivityChanges,
    hasInternetAccess: hasInternetAccess,
    statusChanges: statusChanges,
    isForeground: isForeground,
    createLifecycleListener: createLifecycleListener,
  );

  /// The single host this app asks "is the internet reachable?".
  ///
  /// `internet_connection_checker_plus` defaults to four
  /// (`internet_connection.dart:97-106`): `one.one.one.one`, `icanhazip.com`,
  /// `jsonplaceholder.typicode.com` and `pokeapi.co`. The last two are
  /// sample-data endpoints — a traffic capture of a shipping app should not
  /// show it calling a Pokémon API. Cloudflare's resolver endpoint is the one
  /// kept: reachability is the business it is in, it answers HEAD, and it
  /// receives nothing from this app beyond the request line.
  ///
  /// The 3-second HEAD timeout is the package default
  /// (`internet_check_option.dart:58`) and is left alone.
  ///
  /// Pinned by `test/services/connectivity_service_test.dart`. A second entry
  /// here is a product decision, not a tuning knob; an app that needs another
  /// host overrides it through carina's config tier rather than here.
  @visibleForTesting
  static final List<InternetCheckOption> probeCheckOptions = List.unmodifiable([
    InternetCheckOption(uri: Uri.parse('https://one.one.one.one')),
  ]);

  // coverage:ignore-start
  /// This app's own probe. `InternetConnection()` is a factory for the
  /// package's defaults singleton (`internet_connection.dart:58,115`), so
  /// `createInstance` is the only way to choose the hosts.
  ///
  /// One instance, shared by both call sites: each instance owns a status
  /// controller and a poll timer (`internet_connection.dart:112,135,233`).
  static final InternetConnection _probe = InternetConnection.createInstance(
    customCheckOptions: probeCheckOptions,
    useDefaultOptions: false,
  );

  static Future<bool> _defaultHasInternetAccess() => _probe.hasInternetAccess;

  /// The real app's foreground test. A null [lifecycleState] means no lifecycle
  /// message has been delivered yet, which happens only during startup — treat
  /// that as foreground so the startup baseline is not suppressed.
  ///
  /// Safe at this call site: `runCarina()` calls
  /// `WidgetsFlutterBinding.ensureInitialized()` before
  /// `ConnectivityService.instance.initialize()`. An app that calls
  /// `initialize()` itself must do the same.
  static bool _defaultIsForeground() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  /// Subscribes to the real app lifecycle. Needs a live `WidgetsBinding`, the
  /// same constraint [_defaultIsForeground] documents, so tests inject a
  /// listener-free replacement and drive [resample] / [handlePause] directly.
  static AppLifecycleListener _defaultLifecycleListener(
    VoidCallback onResume,
    VoidCallback onPause,
  ) => AppLifecycleListener(onResume: onResume, onPause: onPause);

  static AppLifecycleListener? _noLifecycleListener(
    VoidCallback onResume,
    VoidCallback onPause,
  ) => null;
  // coverage:ignore-end

  static final ConnectivityService _realInstance = ConnectivityService._();
  static ConnectivityService? _testOverride;

  /// App-wide connectivity state. Returns the test override when installed,
  /// else the real singleton. `_realInstance` is lazy, so with an override
  /// installed the production plugin listeners are never constructed.
  static ConnectivityService get instance => _testOverride ?? _realInstance;

  /// Installs a replacement service for tests. Pass null to restore the real
  /// singleton. Mirrors `HttpService.setInstanceForTesting`.
  @visibleForTesting
  static void setInstanceForTesting(ConnectivityService? override) {
    _testOverride = override;
  }

  /// Consecutive foreground reachability failures required before publishing
  /// `false`. One failure is not evidence — the probe runs from this app's uid,
  /// and Android firewalls that uid whenever the app leaves the foreground.
  ///
  /// It stays at 2 now that [probeCheckOptions] holds a single host: the
  /// package polls every 10 seconds (`internet_connection.dart:94`), so two
  /// consecutive failures already span a real interval of unreachability
  /// rather than one blip at Cloudflare. A third would delay every genuine
  /// outage report by another poll, which is the commoner case.
  static const int _unreachableFailuresToPublish = 2;

  final Future<List<ConnectivityResult>> Function() _checkConnectivityResults;
  final Stream<List<ConnectivityResult>> Function() _connectivityChanges;
  final Future<bool> Function() _hasInternetAccess;
  final Stream<InternetStatus> Function() _statusChanges;
  final bool Function() _isForeground;
  final AppLifecycleListener? Function(
    VoidCallback onResume,
    VoidCallback onPause,
  )
  _createLifecycleListener;

  int _consecutiveUnreachable = 0;

  /// Current connectivity state (cached for synchronous access)
  bool _isOnline = true;

  /// Whether the device has internet, as last judged in the foreground.
  bool get isOnline => _isOnline;

  /// Whether this app is currently allowed to use the network by the platform.
  bool get isForeground => _isForeground();

  /// Whether this app can send a request right now.
  ///
  /// Read this — not [isOnline] — before issuing a network request. [isOnline]
  /// answers "does the device have internet"; this answers "will my socket be
  /// allowed out", which is the question a caller about to send actually has.
  bool get canUseNetwork => isOnline && isForeground;

  StreamController<bool>? _connectivityController;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<InternetStatus>? _internetSubscription;
  AppLifecycleListener? _lifecycleListener;
  StreamController<bool>? _canUseNetworkController;
  bool? _lastCanUseNetwork;

  /// Stream that emits true when online, false when offline.
  ///
  /// Emits only on a change, and only from evidence gathered while this app is
  /// in the foreground: Android firewalls a backgrounded app's sockets, so a
  /// probe taken then measures the firewall rather than the network.
  ///
  /// Within the foreground, the two kinds of bad news are not equal:
  ///   * no network interface (airplane mode) emits `false` immediately
  ///   * a failed reachability probe emits `false` only on the second
  ///     consecutive failure; any success resets that count and emits `true`
  ///
  /// There is no debounce timer.
  Stream<bool> get connectivityStream =>
      (_connectivityController ??= StreamController<bool>.broadcast()).stream;

  /// Stream that emits when [canUseNetwork] changes.
  ///
  /// Listen to this — not [connectivityStream] — to be told when network work
  /// becomes possible. [connectivityStream] reports the device's state, which
  /// does not change when this app merely gains or loses the foreground.
  Stream<bool> get canUseNetworkStream =>
      (_canUseNetworkController ??= StreamController<bool>.broadcast()).stream;

  /// Takes the startup baseline and starts listening for changes.
  ///
  /// Call once during app startup, before `runApp()`.
  Future<void> initialize() async {
    // Startup baseline. No listeners exist yet, so nothing is published.
    _isOnline = await _checkReachability() == _Reachability.online;
    _lastCanUseNetwork = canUseNetwork;

    _connectivitySubscription = _connectivityChanges().listen((_) async {
      if (!_isForeground()) return;
      final reachability = await _checkReachability();
      // The probe takes seconds — one HEAD request with a 3 s timeout. If the
      // app left the foreground while it ran, it measured Android's firewall
      // on this app's uid and says nothing about the device.
      if (!_isForeground()) return;
      _applyReachability(reachability);
    });

    _internetSubscription = _statusChanges().listen((status) {
      if (!_isForeground()) return;
      _applyReachability(
        status == InternetStatus.connected
            ? _Reachability.online
            : _Reachability.unreachable,
      );
    });

    _lifecycleListener = _createLifecycleListener(
      // Adapter for the real listener's VoidCallback; tests drive `resample`
      // directly, so this closure body only ever runs in production.
      () => unawaited(resample()), // coverage:ignore-line
      handlePause,
    );
  }

  /// Re-read the network after a foreground return.
  ///
  /// Both upstream sources are edge-triggered, and an edge the foreground gate
  /// drops is gone for good: `internet_connection_checker_plus` advances its
  /// own last-status on every poll whether or not it emitted
  /// (`internet_connection.dart:229-235`), so it never repeats a change this
  /// app declined to hear. Without this re-read, one dropped edge leaves
  /// [isOnline] wrong for the rest of the process.
  @visibleForTesting
  Future<void> resample() async {
    final reachability = await _checkReachability();
    if (!_isForeground()) return;
    _applyReachability(reachability);
    _emitCanUseNetwork(foreground: true);
  }

  /// Record the app leaving the foreground.
  @visibleForTesting
  void handlePause() {
    // A failure counted before a background gap is not corroboration for one
    // after it, so the count lives within a single foreground session.
    _consecutiveUnreachable = 0;
    _emitCanUseNetwork(foreground: false);
  }

  /// Fold one foreground observation into the published state.
  void _applyReachability(_Reachability reachability) {
    switch (reachability) {
      case _Reachability.online:
        _consecutiveUnreachable = 0;
        _publish(isOnline: true, reason: 'recovered');
      case _Reachability.noNetwork:
        _publish(isOnline: false, reason: 'noNetwork');
      case _Reachability.unreachable:
        _consecutiveUnreachable++;
        if (_consecutiveUnreachable >= _unreachableFailuresToPublish) {
          _publish(
            isOnline: false,
            reason: 'unreachable x$_consecutiveUnreachable',
          );
        }
    }
  }

  /// Cache and emit a state change, once, with its reason.
  void _publish({required bool isOnline, required String reason}) {
    if (isOnline == _isOnline) return;
    _isOnline = isOnline;
    CarinaLogger.info(
      '${isOnline ? 'online' : 'offline'} ($reason)',
      channel: 'CONNECTIVITY',
    );
    _connectivityController?.add(_isOnline);
    _emitCanUseNetwork();
  }

  /// Emit a [canUseNetwork] change, once.
  ///
  /// [foreground] is passed explicitly by the lifecycle callbacks, which know
  /// the state they are reporting; relying on the binding to have been updated
  /// by the time the callback runs would make the emission order-dependent.
  void _emitCanUseNetwork({bool? foreground}) {
    final value = _isOnline && (foreground ?? isForeground);
    if (value == _lastCanUseNetwork) return;
    _lastCanUseNetwork = value;
    _canUseNetworkController?.add(value);
  }

  /// Classify the current connectivity into a [_Reachability].
  ///
  /// Any thrown error is [_Reachability.unreachable]: an exception says the
  /// check could not be completed, never that the device has no network.
  Future<_Reachability> _checkReachability() async {
    try {
      final results = await _checkConnectivityResults();

      if (results.contains(ConnectivityResult.none)) {
        return _Reachability.noNetwork;
      }

      return await _hasInternetAccess()
          ? _Reachability.online
          : _Reachability.unreachable;
    } on Object catch (error) {
      // The state change alone says "unreachable" and never says why. Without
      // this, a plugin or DNS failure is indistinguishable from an offline
      // device in a crash report.
      CarinaLogger.warning(
        'reachability check failed, treating as unreachable',
        channel: 'CONNECTIVITY',
        error: error,
      );
      return _Reachability.unreachable;
    }
  }

  /// Cancels every subscription and closes both streams.
  ///
  /// Typically not needed: this is a singleton that lives for the app's
  /// lifetime.
  void dispose() {
    _connectivitySubscription?.cancel();
    _internetSubscription?.cancel();
    _lifecycleListener?.dispose();
    _connectivityController?.close();
    _canUseNetworkController?.close();
  }
}
