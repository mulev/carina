import 'dart:async';

import 'package:carina/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

/// The override is never initialized, so it opens no subscriptions.
ConnectivityService _buildOverride() => ConnectivityService.forTesting(
  checkConnectivity: () async => const <ConnectivityResult>[
    ConnectivityResult.wifi,
  ],
  connectivityChanges: () => const Stream<List<ConnectivityResult>>.empty(),
  hasInternetAccess: () async => true,
  statusChanges: () => const Stream<InternetStatus>.empty(),
  isForeground: () => true,
);

void main() {
  // Always clear the override so it never leaks into another test or into the
  // real-singleton reads in connectivity_service_test.dart.
  tearDown(() => ConnectivityService.setInstanceForTesting(null));

  test('setInstanceForTesting installs the override as instance', () {
    final override = _buildOverride();

    ConnectivityService.setInstanceForTesting(override);

    expect(ConnectivityService.instance, same(override));
  });

  test('setInstanceForTesting(null) restores the real singleton', () {
    final override = _buildOverride();
    ConnectivityService.setInstanceForTesting(override);
    expect(ConnectivityService.instance, same(override));

    ConnectivityService.setInstanceForTesting(null);

    expect(ConnectivityService.instance, isNot(same(override)));
  });
}
