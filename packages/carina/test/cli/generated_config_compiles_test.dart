import 'package:carina/carina.dart';
import 'package:carina/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/generated_config_sample.g.dart';

/// The carina half of the cross-package contract with `carina_cli`.
///
/// `fixtures/generated_config_sample.g.dart` is real `carina generate` output,
/// committed here so the carina suite compiles it against the live API: a
/// renamed `CarinaConfig` parameter, or a constant the emitter stops writing,
/// breaks this file. `carina_cli/test/generate/config_emitter_test.dart` holds
/// the other half — it asserts the emitter still produces these exact bytes.
void main() {
  test('the generated constants build the config carina boots on', () {
    final config = CarinaConfig(
      appId: carinaAppId,
      appName: carinaAppName,
      shakeChannelName: carinaShakeChannel,
      slots: CarinaSlots(home: (context) => const SizedBox.shrink()),
    );

    expect(config.appId, 'dev.madbunnies.fablum');
    expect(config.appName, 'Fablum');
    expect(config.shakeChannel, 'dev.madbunnies.fablum/shake');
  });

  test('the generated User-Agent is the one HttpService signs with', () {
    final service = HttpService(userAgent: carinaUserAgent);

    expect(service.userAgent, startsWith('Fablum/3.1.0 (+https://'));
    expect(service.userAgent, isNot(HttpService.defaultUserAgent));
  });

  test('the remaining constants carry the app identity verbatim', () {
    expect(carinaAppVersion, '3.1.0');
    expect(carinaDisplayNames, isEmpty);
    expect(carinaSupportEmail, 'support@madbunnies.dev');
    expect(carinaHomepage, 'https://madbunnies.dev/apps/fablum/');
  });
}
