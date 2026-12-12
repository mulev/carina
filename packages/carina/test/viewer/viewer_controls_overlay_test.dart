// Ported from fablum's
// `test/features/reader/widgets/reader_controls_overlay_test.dart` — the
// overlay-level behaviour the bar suites do not cover — plus the one case
// that survives from `reader_controls_overlay_chapter_label_test.dart`:
// "is blank before the reader reports a position". The other three resolved a
// chapter out of `Publication.tableOfContents`, which is the app's job here,
// so they stay in fablum.
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';
import 'viewer_test_doubles.dart';

void main() {
  late FakeViewerNavigator navigator;

  setUp(() => navigator = FakeViewerNavigator(unitCount: 10, unitIndex: 4));
  tearDown(() => navigator.dispose());

  Future<void> pumpOverlay(
    WidgetTester tester, {
    required bool visible,
    bool canAcceptTaps = true,
    ViewerPosition? position,
    ViewerSlots slots = const ViewerSlots(),
  }) => pumpCarinaApp(
    tester,
    child: ViewerControlsOverlay(
      visible: visible,
      canAcceptTaps: canAcceptTaps,
      title: 'Test Item',
      navigator: navigator,
      position: position,
      slots: slots,
      onClose: () {},
      onSettingsTap: () {},
      onContentsTap: () {},
      onInteraction: () {},
    ),
  );

  List<IgnorePointer> gates(WidgetTester tester) => [
    for (final bar in [ViewerTopBar, ViewerBottomBar])
      tester.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byType(bar),
              matching: find.byType(IgnorePointer),
            )
            .first,
      ),
  ];

  List<AnimatedOpacity> fades(WidgetTester tester) => [
    for (final bar in [ViewerTopBar, ViewerBottomBar])
      tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(bar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      ),
  ];

  group('ViewerControlsOverlay', () {
    testWidgets('renders both bars', (tester) async {
      await pumpOverlay(tester, visible: true);

      expect(find.byType(ViewerTopBar), findsOneWidget);
      expect(find.byType(ViewerBottomBar), findsOneWidget);
    });

    testWidgets('fades the bars in when visible', (tester) async {
      await pumpOverlay(tester, visible: true);

      expect(fades(tester).map((f) => f.opacity), everyElement(1.0));
      expect(gates(tester).map((g) => g.ignoring), everyElement(isFalse));
    });

    testWidgets('fades the bars out and stops their pointers when hidden', (
      tester,
    ) async {
      await pumpOverlay(tester, visible: false);

      expect(fades(tester).map((f) => f.opacity), everyElement(0.0));
      expect(gates(tester).map((g) => g.ignoring), everyElement(isTrue));
    });

    testWidgets('refuses taps for the frame that revealed the bars', (
      tester,
    ) async {
      await pumpOverlay(tester, visible: true, canAcceptTaps: false);

      expect(gates(tester).map((g) => g.ignoring), everyElement(isTrue));
      expect(fades(tester).map((f) => f.opacity), everyElement(1.0));
    });

    testWidgets('leaves the middle of the screen free of pointer targets', (
      tester,
    ) async {
      await pumpOverlay(tester, visible: true);

      final middle = tester.getCenter(find.byType(ViewerControlsOverlay));
      final hitTopBar = find
          .byType(ViewerTopBar)
          .evaluate()
          .single
          .size!
          .contains(middle);
      expect(hitTopBar, isFalse);
    });

    testWidgets('renders no section label before a position arrives', (
      tester,
    ) async {
      await pumpOverlay(tester, visible: true);

      expect(find.text('Test Item'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets('renders the section label the position carries', (
      tester,
    ) async {
      await pumpOverlay(
        tester,
        visible: true,
        position: const ViewerPosition(progress: 0.3, sectionLabel: 'Part Two'),
      );

      // Once under the title, once beside the percentage.
      expect(find.text('Part Two'), findsNWidgets(2));
    });

    testWidgets('an unfilled slot removes its affordance', (tester) async {
      await pumpOverlay(tester, visible: true);

      expect(find.byIcon(Icons.tune), findsNothing);
      expect(find.byIcon(Icons.list), findsNothing);
    });

    testWidgets('a filled slot restores its affordance', (tester) async {
      await pumpOverlay(
        tester,
        visible: true,
        slots: ViewerSlots(
          settingsSheet: (context, controller) => const SizedBox(),
          contentsSheet: (context, controller) => const SizedBox(),
        ),
      );

      expect(find.byIcon(Icons.tune), findsOneWidget);
      expect(find.byIcon(Icons.list), findsOneWidget);
    });

    testWidgets('the transport slot replaces the navigation row', (
      tester,
    ) async {
      await pumpOverlay(
        tester,
        visible: true,
        slots: ViewerSlots(transportRow: (context) => const Text('transport')),
      );

      expect(find.text('transport'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNothing);
    });
  });
}
