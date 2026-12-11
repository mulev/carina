import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:carina_example/garden.dart';
import 'package:carina_example/l10n/app_localizations.dart';
import 'package:carina_example/plant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mounts [child] the way the reference app mounts its own screens.
Future<void> pumpGarden(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: CarinaTheme.light(),
      localizationsDelegates: const [
        FallbackMaterialLocalizationsDelegate(),
        FallbackCupertinoLocalizationsDelegate(),
        ...CarinaLocalizations.localizationsDelegates,
        ...AppLocalizations.localizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// The rows the tile at [index] offers, read off the menu widget.
///
/// A real long press drives `CupertinoContextMenu`'s route animation, which
/// rebuilds the cell in three tree locations at once; carina's own suite reads
/// the rows off the widget for the same reason.
List<ItemAction> menuRows(WidgetTester tester, int index) => tester
    .widgetList<ItemContextMenu>(find.byType(ItemContextMenu))
    .elementAt(index)
    .actions;

void main() {
  group('the generic contract holds for a non-book domain', () {
    test('a plant is readable through carina\'s item contract', () {
      expect(sampleGarden, hasLength(greaterThan(1)));

      final CarinaItem item = sampleGarden.first;
      final plant = sampleGarden.first;

      expect(item.id, plant.id);
      expect(item.title, plant.nickname);
      expect(item.subtitle, plant.species.commonName);
      expect(item.kind, plantKinds[plant.species.kind]);
      expect(item.addedAt, plant.addedAt);
      expect(item.openedAt, plant.lastWatered);
      expect(item.cover, plant.photo);
    });

    test('every declared kind is the app\'s own, with no file shape', () {
      expect(plantKinds, hasLength(PlantKind.values.length));
      for (final kind in plantKinds.values) {
        expect(kind.extensions, isEmpty);
        expect(kind.mimeTypes, isEmpty);
        expect(kind.magicBytes, isNull);
      }
    });

    testWidgets('the grid renders one tile per plant', (tester) async {
      expect(sampleGarden, hasLength(greaterThan(1)));
      final garden = Garden(sampleGarden);

      await pumpGarden(
        tester,
        CollectionGrid<Plant>(
          items: garden.plants,
          onOpen: (_) {},
          actions: garden.actionsFor,
        ),
      );

      expect(
        find.byType(CarinaItemTile, skipOffstage: false),
        findsNWidgets(sampleGarden.length),
      );
      for (final plant in sampleGarden) {
        expect(
          find.text(plant.species.commonName, skipOffstage: false),
          findsWidgets,
          reason: '${plant.nickname} lost its subtitle',
        );
      }
    });

    testWidgets('the long-press menu carries the app\'s own words', (
      tester,
    ) async {
      final garden = Garden(sampleGarden);
      final watered = garden.plants.first;

      await pumpGarden(
        tester,
        CollectionGrid<Plant>(
          items: garden.plants,
          onOpen: (_) {},
          actions: garden.actionsFor,
        ),
      );

      final rows = menuRows(tester, 0);
      final context = tester.element(find.byType(CarinaItemTile).first);

      expect(rows.map((row) => row.label(context)), [
        'Water',
        'Repot',
        'Delete',
      ]);

      await rows.first.onInvoke();
      await tester.pumpAndSettle();

      expect(
        garden.byId(watered.id)!.lastWatered!.isAfter(watered.lastWatered!),
        isTrue,
      );
      for (final other in garden.plants.where((p) => p.id != watered.id)) {
        expect(
          other.lastWatered,
          sampleGarden.firstWhere((p) => p.id == other.id).lastWatered,
          reason: 'watering one plant touched ${other.nickname}',
        );
      }
    });

    testWidgets('carina orders the garden by a word it does not know', (
      tester,
    ) async {
      final thirstFirst = Garden(sampleGarden).byThirst();

      expect(
        thirstFirst.map((plant) => plant.openedAt),
        orderedEquals(
          [...sampleGarden.map((plant) => plant.lastWatered)]
            ..sort((a, b) => a!.compareTo(b!)),
        ),
      );

      await pumpGarden(
        tester,
        CollectionGrid<Plant>(
          items: thirstFirst,
          onOpen: (_) {},
          actions: (_) => const <ItemAction>[],
        ),
      );

      expect(
        tester
            .widgetList<CarinaItemTile>(find.byType(CarinaItemTile))
            .first
            .title,
        thirstFirst.first.nickname,
      );
    });
  });
}
