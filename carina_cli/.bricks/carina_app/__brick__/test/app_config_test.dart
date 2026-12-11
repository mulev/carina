import 'package:flutter_test/flutter_test.dart';
import 'package:{{{app_name}}}/main.dart';

void main() {
  // `appConfig` is a lazy top-level and `main()` is the only thing that reads
  // it, so a composition that throws — a selling strategy handed no store, a
  // facet pointed at something the pubspec does not declare — would otherwise
  // first show up on a device. Reading it here boots nothing and still proves
  // every value `runCarina` is given can be built.
  test('the config main() boots is constructible', () {
    expect(appConfig.appId, '{{{application_id}}}');
    expect(appConfig.appName, '{{{display_name}}}');
    expect(appConfig.shakeChannel, '{{{channel_prefix}}}/shake');
  });
}
