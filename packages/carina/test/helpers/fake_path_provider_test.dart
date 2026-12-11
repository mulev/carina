import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'fake_path_provider.dart';

void main() {
  // Captured while main() builds the suite, before any test has run.
  final original = PathProviderPlatform.instance;

  test('answers the installed documents path', () async {
    installFakePathProvider('/isolated/docs');

    expect(
      await PathProviderPlatform.instance.getApplicationDocumentsPath(),
      '/isolated/docs',
    );
  });

  test('defaults to /app/docs', () async {
    installFakePathProvider();

    expect(
      await PathProviderPlatform.instance.getApplicationDocumentsPath(),
      '/app/docs',
    );
  });

  // Runs after both cases above, so a missing tear-down shows up here.
  test('the previous platform is back for the next test', () {
    expect(PathProviderPlatform.instance, same(original));
  });
}
