import 'package:integration_test/integration_test.dart';

import 'collection_smoke_test.dart' as collection_smoke;

/// Every integration suite, in one entry point.
///
/// `flutter test integration_test/all_tests.dart` boots the app once and runs
/// them all; adding a file here is the whole registration.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  collection_smoke.main();
}
