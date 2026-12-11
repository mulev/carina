import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'app_boot.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app boots to its collection', (tester) async {
    // Reaching the collection screen is the whole claim, and bootToCollection
    // pumps until it exists rather than trusting one pumpAndSettle — see
    // app_boot.dart for why the splash makes that a race.
    await bootToCollection(tester);
  });

  testWidgets('the fixture asset is in this build', (tester) async {
    // Only a build that named the `fixtures` flavor carries it, which is what
    // keeps test data out of a release.
    final raw = await rootBundle.loadString(
      'integration_test/fixtures/sample_plant.json',
    );

    expect(jsonDecode(raw), isA<Map<String, dynamic>>());
  });
}
