import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:carina_example/collection_screen.dart';
import 'package:carina_example/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app boots to its collection', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.byType(PlantCollectionScreen), findsOneWidget);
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
