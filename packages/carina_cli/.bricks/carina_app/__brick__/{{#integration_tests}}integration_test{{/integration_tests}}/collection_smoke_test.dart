import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:{{{app_name}}}/collection_screen.dart';
import 'package:{{{app_name}}}/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the app boots to its collection', (tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(find.byType({{{item_label}}}CollectionScreen), findsOneWidget);
  });

  testWidgets('the fixture asset is in this build', (tester) async {
    // Only a build that named the `fixtures` flavor carries it, which is what
    // keeps test data out of a release.
    final raw = await rootBundle.loadString(
      'integration_test/fixtures/sample_{{{item_noun}}}.json',
    );

    expect(jsonDecode(raw), isA<Map<String, dynamic>>());
  });
}
