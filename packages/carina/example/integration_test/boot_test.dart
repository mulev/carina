import 'package:carina/collection.dart';
import 'package:carina_example/plant.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'app_boot.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generated app boots to first frame', (tester) async {
    await bootToCollection(tester);

    expect(find.byType(CarinaItemTile), findsWidgets);

    // A named plant, not merely "no exception": the collection has to carry
    // the app's own data, which is what makes this a boot test rather than a
    // crash test.
    final titles = tester
        .widgetList<CarinaItemTile>(find.byType(CarinaItemTile))
        .map((tile) => tile.title)
        .toSet();
    expect(
      titles.intersection(sampleGarden.map((p) => p.nickname).toSet()),
      isNotEmpty,
      reason: 'the grid rendered tiles the garden does not contain: $titles',
    );
  });
}
