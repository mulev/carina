import 'package:carina/monetization.dart';
import 'package:carina_iap/carina_iap.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Neither Android nor iOS, so reading `InAppPurchase.instance` registers no
  // real platform — the constructor reads it, and under the default test
  // platform that would build a Play Billing client.
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia);

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('InAppPurchaseStore is the PurchaseStore carina asks for', () {
    expect(InAppPurchaseStore(), isA<PurchaseStore>());
  });
}
