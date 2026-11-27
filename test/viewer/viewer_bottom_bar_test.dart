// Ported from fablum's
// `test/features/reader/widgets/reader_controls_overlay_test.dart`: the 7
// non-TTS `ReaderBottomBar` cases, plus the 5 TTS cases rewritten against
// `ViewerSlots.transportRow`. Carina ships no transport controls, so the icon
// and speed-label assertions moved into this file's own stub row.
import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';
import 'viewer_test_doubles.dart';

void main() {
  late FakeViewerNavigator navigator;

  setUp(() => navigator = FakeViewerNavigator(unitCount: 10));
  tearDown(() => navigator.dispose());

  Future<void> pumpBar(
    WidgetTester tester, {
    required FakeViewerNavigator navigator,
    ViewerPosition? position,
    VoidCallback? onContentsTap,
    Widget? transportRow,
    VoidCallback? onInteraction,
  }) => pumpCarinaApp(
    tester,
    child: ViewerBottomBar(
      navigator: navigator,
      position: position,
      onContentsTap: onContentsTap ?? () {},
      onInteraction: onInteraction ?? () {},
      transportRow: transportRow,
    ),
  );

  group('ViewerBottomBar', () {
    testWidgets('renders an animated progress bar', (tester) async {
      await pumpBar(tester, navigator: navigator);

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
    });

    testWidgets('shows 0% before the navigator reports a position', (
      tester,
    ) async {
      await pumpBar(tester, navigator: navigator);

      expect(find.text('0%'), findsOneWidget);
    });

    testWidgets('renders the reported progress as a whole percentage', (
      tester,
    ) async {
      await pumpBar(
        tester,
        navigator: navigator,
        position: const ViewerPosition(progress: 0.426),
      );

      expect(find.text('43%'), findsOneWidget);
    });

    testWidgets('renders the section label beside the percentage', (
      tester,
    ) async {
      await pumpBar(
        tester,
        navigator: navigator,
        position: const ViewerPosition(progress: 0.5, sectionLabel: 'Part Two'),
      );

      expect(find.text('Part Two'), findsOneWidget);
    });

    testWidgets('calls onContentsTap when the contents button is tapped', (
      tester,
    ) async {
      var contents = false;

      await pumpBar(
        tester,
        navigator: navigator,
        onContentsTap: () => contents = true,
      );
      await tester.tap(find.byIcon(Icons.list));

      expect(contents, isTrue);
    });

    testWidgets('renders the five navigation buttons', (tester) async {
      await pumpBar(
        tester,
        navigator: FakeViewerNavigator(unitCount: 10, unitIndex: 4),
      );

      expect(find.byIcon(Icons.skip_previous), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.list), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
    });

    testWidgets('each navigation button drives the navigator', (tester) async {
      final middle = FakeViewerNavigator(unitCount: 10, unitIndex: 4);
      addTearDown(middle.dispose);

      await pumpBar(tester, navigator: middle);

      await tester.tap(find.byIcon(Icons.chevron_left));
      expect(middle.previousCalls, 1);

      await tester.tap(find.byIcon(Icons.chevron_right));
      expect(middle.nextCalls, 1);

      await tester.tap(find.byIcon(Icons.skip_previous));
      expect(middle.previousSectionCalls, 1);

      await tester.tap(find.byIcon(Icons.skip_next));
      expect(middle.nextSectionCalls, 1);
    });

    testWidgets('the step buttons are disabled at the ends of the item', (
      tester,
    ) async {
      final single = FakeViewerNavigator(unitCount: 1);
      addTearDown(single.dispose);

      await pumpBar(tester, navigator: single);

      expect(
        tester
            .widget<CarinaIconButton>(
              find.widgetWithIcon(CarinaIconButton, Icons.chevron_left),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<CarinaIconButton>(
              find.widgetWithIcon(CarinaIconButton, Icons.chevron_right),
            )
            .onPressed,
        isNull,
      );
    });

    testWidgets('a sectionless navigator renders no section buttons', (
      tester,
    ) async {
      final sectionless = FakeViewerNavigator(
        unitCount: 10,
        hasSections: false,
        unitIndex: 4,
      );
      addTearDown(sectionless.dispose);

      await pumpBar(tester, navigator: sectionless);

      expect(find.byIcon(Icons.skip_previous), findsNothing);
      expect(find.byIcon(Icons.skip_next), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('omits the contents button when no contents slot is wired', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: ViewerBottomBar(navigator: navigator, onInteraction: () {}),
      );

      expect(find.byIcon(Icons.list), findsNothing);
    });
  });

  group('ViewerBottomBar transport slot', () {
    Widget stubTransport({VoidCallback? onPlayPause}) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        CarinaIconButton(
          icon: Icons.play_arrow,
          onPressed: onPlayPause,
          tooltip: 'Play',
        ),
        const Text('1.50×'),
        const CarinaIconButton(
          icon: Icons.close,
          onPressed: null,
          tooltip: 'Stop',
        ),
      ],
    );

    testWidgets('shows the navigation row when the slot returns null', (
      tester,
    ) async {
      await pumpBar(tester, navigator: navigator);

      expect(find.byIcon(Icons.list), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    });

    testWidgets('renders the row the slot returned instead', (tester) async {
      await pumpBar(
        tester,
        navigator: navigator,
        transportRow: stubTransport(),
      );

      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.list), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
    });

    testWidgets("the slot's own buttons receive their taps", (tester) async {
      var played = false;

      await pumpBar(
        tester,
        navigator: navigator,
        transportRow: stubTransport(onPlayPause: () => played = true),
      );
      await tester.tap(find.byIcon(Icons.play_arrow));

      expect(played, isTrue);
    });

    testWidgets('whatever the slot renders is carried verbatim', (
      tester,
    ) async {
      await pumpBar(
        tester,
        navigator: navigator,
        transportRow: stubTransport(),
      );

      expect(find.text('1.50×'), findsOneWidget);
    });

    testWidgets('the progress readout stays above the slot row', (
      tester,
    ) async {
      await pumpBar(
        tester,
        navigator: navigator,
        position: const ViewerPosition(progress: 0.25),
        transportRow: stubTransport(),
      );

      expect(find.text('25%'), findsOneWidget);
      expect(
        tester.getCenter(find.text('25%')).dy,
        lessThan(tester.getCenter(find.byIcon(Icons.play_arrow)).dy),
      );
    });
  });

  group('ViewerBottomBar hit path', () {
    Future<void> pumpOverRecorder(
      WidgetTester tester, {
      required VoidCallback onPan,
    }) => pumpCarinaApp(
      tester,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (_) => onPan(),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: ViewerBottomBar(navigator: navigator, onInteraction: () {}),
          ),
        ],
      ),
    );

    testWidgets('a drag begun on the background reaches what is beneath', (
      tester,
    ) async {
      var pans = 0;
      await pumpOverRecorder(tester, onPan: () => pans++);

      await tester.dragFrom(
        tester.getRect(find.byType(ViewerBottomBar)).topCenter +
            const Offset(0, 8),
        const Offset(0, -120),
      );

      expect(pans, greaterThan(0));
    });

    testWidgets('a drag begun on a live control reaches nothing', (
      tester,
    ) async {
      var pans = 0;
      await pumpOverRecorder(tester, onPan: () => pans++);

      await tester.dragFrom(
        tester.getCenter(find.byIcon(Icons.chevron_right)),
        const Offset(0, -120),
      );

      expect(pans, 0);
    });
  });
}
