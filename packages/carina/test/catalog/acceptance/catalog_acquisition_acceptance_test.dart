// What a surface's acquisition wiring reaches: the item page the reader has
// open while an add runs, and the two words a failed row's retry carries.
//
// Ported from fablum's opds_download_flow_test.dart, which drove a live
// download manager through a service locator. Carina takes the whole wiring as
// one injected value, so a case states the transfer it is about.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_chrome_harness.dart';
import 'acceptance_catalog_harness.dart';

void main() {
  /// The word the first failed row's retry affordance wears.
  String retryTooltip(WidgetTester tester) => tester
      .widget<Tooltip>(
        find
            .ancestor(
              of: find.byIcon(Icons.refresh_rounded).first,
              matching: find.byType(Tooltip),
            )
            .first,
      )
      .message!;

  group('the open item page follows the acquisition', () {
    testWidgets('the action is a progress bar while an add runs and the '
        'button again when it ends', (tester) async {
      final transfers = ValueNotifier(const CatalogAcquisitionStatus());
      addTearDown(transfers.dispose);
      await openCatalog(
        tester,
        source: acceptanceSource(),
        acquisition: CatalogRowAcquisition(
          statusOf: (_) => transfers.value,
          statusListenable: transfers,
        ),
      );
      await tester.tap(find.text('Item 1'));
      await tester.pumpAndSettle();
      // The single-column band raises the page as a route of its own, which is
      // the case no rebuild of the surface behind it reaches.
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Add to collection'), findsOneWidget);

      transfers.value = acquiring(0.4);
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(CatalogItemPage),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(find.text('Add to collection'), findsNothing);

      transfers.value = const CatalogAcquisitionStatus();
      await tester.pump();

      expect(find.text('Add to collection'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CatalogItemPage),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('a host that gives no listenable keeps the page it built', (
      tester,
    ) async {
      final transfers = ValueNotifier(const CatalogAcquisitionStatus());
      addTearDown(transfers.dispose);
      await openCatalog(
        tester,
        source: acceptanceSource(),
        acquisition: CatalogRowAcquisition(statusOf: (_) => transfers.value),
      );
      await tester.tap(find.text('Item 1'));
      await tester.pumpAndSettle();

      transfers.value = acquiring(0.4);
      await tester.pump();

      expect(find.text('Add to collection'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CatalogItemPage),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNothing,
      );
    });
  });

  group("a failed row's retry", () {
    testWidgets('a host that gives both words announces one and labels the '
        'other', (tester) async {
      final handle = tester.ensureSemantics();
      await openCatalog(
        tester,
        source: acceptanceSource(),
        acquisition: CatalogRowAcquisition(
          statusOf: (_) => acquireFailed,
          retryTooltip: 'Retry',
          retrySemanticLabel: 'Download failed. Double tap to retry.',
        ),
        // A failed row's ring is indeterminate and schedules frames forever.
        settle: false,
      );

      expect(retryTooltip(tester), 'Retry');
      expect(
        find.bySemanticsLabel('Download failed. Double tap to retry.'),
        findsWidgets,
      );
      expect(find.bySemanticsLabel('Retry'), findsNothing);
      handle.dispose();
    });

    testWidgets('a host that gives one word uses it for both', (tester) async {
      final handle = tester.ensureSemantics();
      await openCatalog(
        tester,
        source: acceptanceSource(),
        acquisition: CatalogRowAcquisition(
          statusOf: (_) => acquireFailed,
          retryTooltip: 'Retry',
        ),
        settle: false,
      );

      expect(retryTooltip(tester), 'Retry');
      expect(find.bySemanticsLabel('Retry'), findsWidgets);
      handle.dispose();
    });
  });
}
