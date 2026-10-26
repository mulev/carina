import 'package:carina_example/collection_screen.dart';
import 'package:carina_example/main.dart' as app;
import 'package:flutter_test/flutter_test.dart';

/// Boots the real app and waits until the collection screen is on screen.
///
/// `pumpAndSettle` is not enough here: carina holds the splash for
/// `CarinaConfig.splashMinimumDuration` while `onReady` opens and seeds the
/// store, and the splash's own spinner never stops animating. So this pumps
/// until the screen the app routes to actually exists.
Future<void> bootToCollection(
  WidgetTester tester, {
  Duration deadline = const Duration(seconds: 60),
}) async {
  app.main();
  var waited = Duration.zero;
  const step = Duration(milliseconds: 250);
  while (waited < deadline &&
      find.byType(PlantCollectionScreen).evaluate().isEmpty) {
    await tester.pump(step);
    waited += step;
  }
  expect(
    find.byType(PlantCollectionScreen),
    findsOneWidget,
    reason: 'the app did not reach its first screen within $deadline',
  );
}
