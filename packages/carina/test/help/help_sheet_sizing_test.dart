// How tall the sheet is and where a drag leaves it. `help_sheet_test.dart`
// pins what the hub and the FAQ render, `help_sheet_dismissal_test.dart` pins
// how long the composer's controller lives; sizing is a third subject, and a
// file holding it alongside either of those would pass 300 lines.
//
// Walk row HLP-17 is why it exists: a drag that stops short of dismissal has
// to rest where it was released instead of springing back to the opening
// height. Which widget receives the drag decides that — a drag over the
// scrollable body reaches the sheet's own extent, a drag over the chrome
// reaches the modal route instead. These cases pin the body path, which is the
// one the accepted ruling is about.
import 'package:carina/design_system.dart';
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'help_test_harness.dart';

// `tester.drag` spends this much of its offset reaching the touch slop, so the
// sheet travels `offset - kDragSlopDefault`.
const _slop = kDragSlopDefault;

void main() {
  // The surface sizes the walk used: a 393x852 phone and a 1032x1376 tablet.
  // `HelpSheet.show` opens at 0.85 of the surface and `CarinaBottomSheet.show`
  // defaults its minimum to 0.4, so the phone rests between 340.8 and 724.2.
  const phone = Size(393, 852);
  const tablet = Size(1032, 1376);

  void useSurface(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  double sheetHeight(WidgetTester tester) =>
      tester.getSize(find.byType(CarinaBottomSheet)).height;

  Future<void> dragBody(WidgetTester tester, double by) async {
    await tester.drag(find.byKey(HelpSheet.hubKey), Offset(0, by));
    await tester.pumpAndSettle();
  }

  group('help sheet sizing', () {
    testWidgets('a phone drag short of dismissal rests where it was released', (
      tester,
    ) async {
      useSurface(tester, phone);
      await openHelpSheet(tester);
      expect(sheetHeight(tester), closeTo(0.85 * phone.height, 0.5));

      await dragBody(tester, 210);

      expect(
        sheetHeight(tester),
        closeTo(0.85 * phone.height - (210 - _slop), 0.5),
        reason:
            'the sheet must stay where the drag left it rather than spring '
            'back to its opening height',
      );
      expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
    });

    testWidgets('a long phone drag still dismisses the sheet', (tester) async {
      useSurface(tester, phone);
      await openHelpSheet(tester);

      // 420 pt leaves 324.2, under the 340.8 minimum, so the extent clamps
      // there and `shouldCloseOnMinExtent` pops the route.
      await dragBody(tester, 420);

      expect(find.byKey(HelpSheet.hubKey), findsNothing);
      expect(find.text('Open Help'), findsOneWidget);
    });

    for (final distance in [210.0, 540.0]) {
      testWidgets('a ${distance.toInt()} pt tablet drag rests where it was '
          'released too', (tester) async {
        useSurface(tester, tablet);
        await openHelpSheet(tester);
        expect(sheetHeight(tester), closeTo(0.85 * tablet.height, 0.5));

        await dragBody(tester, distance);

        expect(
          sheetHeight(tester),
          closeTo(0.85 * tablet.height - (distance - _slop), 0.5),
          reason:
              'sizing is not per-device: the tablet rests where a drag '
              'leaves it on the same terms as the phone',
        );
        expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
      });
    }

    // Parity record, not a design goal. A drag that starts on the handle bar
    // or the header row never reaches the sheet's extent: those sit outside
    // the scrollable, so Flutter's `showModalBottomSheet` claims the gesture
    // for the modal route — `enableDrag` defaults to true and carina has not
    // changed it — and a release above half the sheet's height animates the
    // route back to where it opened. fablum at `main` behaves the same way.
    // Pinned here so that turning `enableDrag` off is a deliberate change
    // rather than an accident.
    for (final (label, surface) in [('phone', phone), ('tablet', tablet)]) {
      testWidgets('a $label drag on the chrome returns to the opening '
          'extent', (tester) async {
        useSurface(tester, surface);
        await openHelpSheet(tester);
        final opening = sheetHeight(tester);
        final sheet = find.byType(CarinaBottomSheet);

        await tester.dragFrom(
          tester.getTopLeft(sheet) + Offset(tester.getSize(sheet).width / 2, 8),
          const Offset(0, 210),
        );
        await tester.pumpAndSettle();

        expect(sheetHeight(tester), closeTo(opening, 0.5));
        expect(find.byKey(HelpSheet.hubKey), findsOneWidget);
      });
    }
  });
}
