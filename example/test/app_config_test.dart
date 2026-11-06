import 'package:carina_example/carina.g.dart';
import 'package:carina_example/main.dart';
import 'package:carina_example/main_minimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the app subscribes to the channel carina.yaml declares', () {
    expect(appConfig.shakeChannel, carinaShakeChannel);
  });

  test('the minimal entrypoint names the same channel', () {
    expect(minimalConfig.shakeChannel, carinaShakeChannel);
    expect(minimalConfig.appName, startsWith(carinaAppName));
  });
}
