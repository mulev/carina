// The facet's end-to-end coverage: the real scaffold, the real chrome and the
// real dock, with only the renderer faked. The example app arrives in a later
// phase, so this is a widget-level flow rather than an integration test.
import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'viewer_test_doubles.dart';

void main() {
  late FakeViewerNavigator navigator;
  late StubRenderer renderer;

  tearDown(() => navigator.dispose());

  Future<void> pumpViewer(
    WidgetTester tester, {
    bool hasSections = true,
  }) async {
    navigator = FakeViewerNavigator(unitCount: 40, hasSections: hasSections);
    renderer = StubRenderer();

    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: StatefulBuilder(
          builder: (context, setState) => ViewerScaffold(
            title: 'Flow Item',
            navigator: navigator,
            renderer: renderer.build,
            onClose: () {},
            slots: ViewerSlots(
              pageDock: (context, dismiss) => PageDock(
                unitCount: 40,
                currentUnitIndex: navigator.unitIndex,
                initialThumbnails: const {},
                thumbnails: const Stream<PageThumbnail>.empty(),
                onUnitSelected: (index) {
                  navigator.goToUnit(index);
                  dismiss();
                },
                onDismiss: dismiss,
                // The chrome's own auto-hide owns the lifetime here.
                autoDismissAfter: Duration.zero,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  double topBarOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      )
      .opacity;

  testWidgets('open, step, scrub and let the chrome go', (tester) async {
    await pumpViewer(tester);

    // The chrome starts out of the way.
    expect(topBarOpacity(tester), 0.0);

    // A tap the renderer did not consume brings the bars in.
    renderer.reportTapAt(const Offset(200, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(topBarOpacity(tester), 1.0);
    expect(find.text('Flow Item'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);

    // The next-unit button advances the renderer, and the readout follows.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump(Duration.zero);
    expect(navigator.nextCalls, 1);
    expect(find.text('3%'), findsOneWidget);

    // The contents button opens the dock rather than a sheet.
    await tester.tap(find.byIcon(Icons.list));
    // Twice: the first frame mounts the dock and starts its entrance ticker,
    // the second runs it to the end.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(PageDock), findsOneWidget);

    // A tap on an off-centre thumbnail resolves to that unit, not the
    // neighbour the rest grid would have picked.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('page-dock-thumb-6')),
        matching: find.byType(Container),
      ),
    );
    await tester.pump(Duration.zero);
    expect(navigator.unitJumps, [6]);

    // Selecting dismissed the dock and handed the screen back to the chrome.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PageDock), findsNothing);
    expect(topBarOpacity(tester), 1.0);

    // Which then goes away on its own.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 250));
    expect(topBarOpacity(tester), 0.0);
  });

  testWidgets('a sectionless item never reaches for a section', (tester) async {
    await pumpViewer(tester, hasSections: false);

    renderer.reportTapAt(const Offset(200, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byIcon(Icons.skip_previous), findsNothing);
    expect(find.byIcon(Icons.skip_next), findsNothing);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump(Duration.zero);
    await tester.tap(find.byIcon(Icons.list));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('page-dock-thumb-3')),
        matching: find.byType(Container),
      ),
    );
    await tester.pump(Duration.zero);

    expect(navigator.nextCalls, 1);
    expect(navigator.unitJumps, [3]);
    expect(navigator.nextSectionCalls, 0);
    expect(navigator.previousSectionCalls, 0);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 250));
  });
}
