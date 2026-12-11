import 'package:integration_test/integration_test.dart';

import 'boot_test.dart' as boot;
import 'collection_smoke_test.dart' as collection_smoke;
import 'help_sheet_test.dart' as help_sheet;

/// Every integration suite, in one entry point.
///
/// `flutter test integration_test/all_tests.dart` boots the app once and runs
/// them all; adding a file here is the whole registration.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  boot.main();
  collection_smoke.main();
  help_sheet.main();
}
