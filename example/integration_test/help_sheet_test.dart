import 'package:carina/help.dart';
import 'package:carina_example/carina.g.dart';
import 'package:carina_example/collection_screen.dart';
import 'package:carina_example/help_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'app_boot.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Phase 26 wrote this flow as a widget test and deferred the device-level
  // port to the reference app, which is the first runnable host carina has.
  testWidgets('full flow: open, FAQ, search, expand, back, act, dismiss', (
    tester,
  ) async {
    await bootToCollection(tester);

    await tester.tap(find.byKey(PlantCollectionScreen.helpButtonKey));
    await tester.pumpAndSettle();
    expect(find.byKey(HelpSheet.hubKey), findsOneWidget);

    // The About section, every value of it from lib/carina.g.dart.
    expect(find.text(carinaAppVersion), findsOneWidget);

    await tester.tap(find.byIcon(Icons.mail_outline));
    await tester.pumpAndSettle();
    expect(find.text(carinaSupportEmail), findsOneWidget);

    // The support email lands in a snack bar, and a messenger shows one at a
    // time. Left up, it queues the watering-guide snack bar this flow asserts
    // further down behind its own four-second timeout — measured on an iOS
    // simulator, where the queue had not drained by then and the assertion
    // found `support@example.com` on screen instead. A physical Android phone
    // got there late enough to pass, which is the kind of pass that means
    // nothing.
    ScaffoldMessenger.of(
      tester.element(find.byKey(HelpSheet.hubKey)),
    ).removeCurrentSnackBar();
    await tester.pump();

    await tester.tap(find.byKey(HelpHubView.faqRowKey));
    await tester.pumpAndSettle();
    expect(find.byKey(HelpSheet.faqKey), findsOneWidget);

    // A query only the repotting answer carries.
    //
    // `enterText` sends `TextInput.show`, so a real Android IME animates in
    // and keeps scheduling frames: `pumpAndSettle` never returns on a device
    // (measured — it hung until the app was closed by hand). Bounded pumps
    // instead, then drop focus so the rest of the flow can settle normally.
    await tester.enterText(find.byKey(HelpFaqView.searchFieldKey), 'drainage');
    await tester.pump(const Duration(milliseconds: 500));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ExpansionTile), findsOneWidget);

    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    expect(find.text(gardenFaqRepotAnswer), findsOneWidget);

    await tester.tap(find.text(gardenFaqRepotLinkLabel));
    await tester.pumpAndSettle();
    expect(find.text(gardenWateringGuide), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(find.byKey(HelpSheet.hubKey), findsOneWidget);

    // The app's own hub row, and the page it opens.
    await tester.tap(find.text(gardenLicencesRowLabel));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    // showLicensePage was handed the resolved display name.
    expect(find.text(carinaAppName), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.drag(find.byKey(HelpSheet.hubKey), const Offset(0, 800));
    await tester.pumpAndSettle();

    expect(find.byKey(HelpSheet.hubKey), findsNothing);
    expect(find.byType(PlantCollectionScreen), findsOneWidget);
  });
}
