import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:carina_example/collection_screen.dart';
import 'package:carina_example/garden.dart';
import 'package:carina_example/l10n/app_localizations.dart';
import 'package:carina_example/plant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> pumpScreen(WidgetTester tester, Garden garden) async {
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
      home: PlantCollectionScreen(garden: garden),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the collection screen mounts with the app title', (
    tester,
  ) async {
    await pumpScreen(tester, Garden(sampleGarden));

    expect(find.text('Carina Garden'), findsOneWidget);
  });

  testWidgets('the help affordance opens the app\'s own help surface', (
    tester,
  ) async {
    await pumpScreen(tester, Garden(sampleGarden));

    await tester.tap(find.byKey(PlantCollectionScreen.helpButtonKey));
    await tester.pumpAndSettle();

    expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
  });

  testWidgets('removing a plant takes its tile off the grid', (tester) async {
    final garden = Garden(sampleGarden);
    await pumpScreen(tester, garden);

    await garden.remove(sampleGarden.first.id);
    await tester.pumpAndSettle();

    expect(
      find.text(sampleGarden.first.nickname, skipOffstage: false),
      findsNothing,
    );
  });
}
