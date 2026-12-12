import 'package:carina/services.dart';
import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// What a consuming app would pass to [HttpService.configure].
const _testUserAgent = 'CarinaTest/1.0 (+https://example.test/)';

HttpService _buildOverride() => HttpService(
  userAgent: _testUserAgent,
  httpClient: MockClient((_) async => http.Response('OK', 200)),
);

void main() {
  setUpAll(CarinaLogger.enableTestMode);
  tearDownAll(CarinaLogger.disableTestMode);

  // Always clear the override so it never leaks into another test or into the
  // instance reads in http_service_test.dart.
  tearDown(HttpService.resetForTesting);

  test('setInstanceForTesting installs the override as instance', () {
    final override = _buildOverride();

    HttpService.setInstanceForTesting(override);

    expect(HttpService.instance, same(override));
  });

  test('setInstanceForTesting(null) restores the configured service', () {
    HttpService.configure(
      userAgent: _testUserAgent,
      httpClient: MockClient((_) async => http.Response('OK', 200)),
    );
    final configured = HttpService.instance;
    final override = _buildOverride();
    HttpService.setInstanceForTesting(override);
    expect(HttpService.instance, same(override));

    HttpService.setInstanceForTesting(null);

    expect(HttpService.instance, same(configured));
    expect(HttpService.instance, isNot(same(override)));
  });
}
