// Written against the scaffold's own contract. The donor equivalent is the
// reader screen's `part` file, which cannot be pumped on its own: it needs a
// flureadium `Publication`.
import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'viewer_test_doubles.dart';

void main() {
  late FakeViewerNavigator navigator;
  late StubRenderer renderer;
  var closed = 0;

  setUp(() {
    closed = 0;
    renderer = StubRenderer();
    navigator = FakeViewerNavigator(unitCount: 10, unitIndex: 4);
  });
  tearDown(() => navigator.dispose());

  Future<void> pumpViewer(
    WidgetTester tester, {
    ViewerSlots slots = const ViewerSlots(),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: ViewerScaffold(
          title: 'Test Item',
          navigator: navigator,
          renderer: renderer.build,
          onClose: () => closed++,
          slots: slots,
        ),
      ),
    );
    await tester.pump();
  }

  /// Reveals the chrome the way a reader does, and settles the fade.
  Future<void> showChrome(WidgetTester tester) async {
    renderer.reportTapAt(const Offset(200, 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  /// Leaves the chrome controller's 300 ms repeat-tap window, which is
  /// measured against the wall clock.
  Future<void> leaveRepeatTapWindow(WidgetTester tester) => tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 350)),
  );

  /// The fade the chrome is currently animating towards: 1.0 up, 0.0 hidden.
  double chromeOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      )
      .opacity;

  group('ViewerScaffold', () {
    testWidgets("builds the app's renderer and hands it a reporter", (
      tester,
    ) async {
      await pumpViewer(tester);

      expect(renderer.isMounted, isTrue);
      expect(find.byType(ColoredBox), findsWidgets);
    });

    testWidgets('starts with the chrome hidden', (tester) async {
      await pumpViewer(tester);

      final opacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(opacity.opacity, 0.0);
    });

    testWidgets('a tap the renderer owns toggles the chrome', (tester) async {
      await pumpViewer(tester);
      await showChrome(tester);

      expect(find.text('Test Item'), findsOneWidget);
      final opacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(opacity.opacity, 1.0);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a tap the top bar owns does not toggle the chrome', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);
      await leaveRepeatTapWindow(tester);

      // Straight onto the close button, reported the way a platform-view
      // renderer reports a tap it did not consume.
      renderer.reportTapAt(tester.getCenter(find.byIcon(Icons.close)));
      await tester.pump();

      final opacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(opacity.opacity, 1.0, reason: 'the chrome stayed up');
      expect(closed, 0, reason: 'a reported tap presses nothing by itself');

      await tester.pump(const Duration(seconds: 5));
    });

    /// Parks the navigator on the first unit, where the backward controls are
    /// disabled, and shows the chrome ready for a reported tap.
    Future<void> showChromeAtStart(WidgetTester tester) async {
      navigator.dispose();
      navigator = FakeViewerNavigator(unitCount: 10);

      await pumpViewer(tester);
      await showChrome(tester);
      await leaveRepeatTapWindow(tester);
    }

    testWidgets('a tap on a disabled chevron_left falls through to the page', (
      tester,
    ) async {
      await showChromeAtStart(tester);

      renderer.reportTapAt(tester.getCenter(find.byIcon(Icons.chevron_left)));
      await tester.pump();

      expect(
        chromeOpacity(tester),
        0.0,
        reason: 'a glyph that cannot act does not claim the tap',
      );
    });

    testWidgets('a tap on a disabled skip_previous falls through to the page', (
      tester,
    ) async {
      await showChromeAtStart(tester);

      renderer.reportTapAt(tester.getCenter(find.byIcon(Icons.skip_previous)));
      await tester.pump();

      expect(chromeOpacity(tester), 0.0);
    });

    testWidgets('a tap on the bar background falls through to the page', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);
      await leaveRepeatTapWindow(tester);

      // Clear of every glyph: the bar's own top edge, where nothing but the
      // background is painted.
      renderer.reportTapAt(
        tester.getRect(find.byType(ViewerBottomBar)).topCenter +
            const Offset(0, 8),
      );
      await tester.pump();

      expect(chromeOpacity(tester), 0.0);
    });

    testWidgets('an enabled chevron_right still acts and keeps the chrome up', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);
      await leaveRepeatTapWindow(tester);

      renderer.reportTapAt(tester.getCenter(find.byIcon(Icons.chevron_right)));
      await tester.pump();

      expect(
        chromeOpacity(tester),
        1.0,
        reason: 'the bar owns a tap on a glyph that can act',
      );

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();

      expect(navigator.nextCalls, 1);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('the chrome auto-hides five seconds after it appears', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 250));

      final opacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.byType(ViewerTopBar),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(opacity.opacity, 0.0);
    });

    testWidgets('onClose fires and carina navigates nowhere itself', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();

      expect(closed, 1);
      expect(find.byType(ViewerScaffold), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a position emitted after the first frame moves the readout', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);

      expect(find.text('44%'), findsOneWidget);

      navigator.emit(const ViewerPosition(progress: 0.75));
      // Zero rather than bare: a stream event is a microtask, and a bare pump
      // runs none while no frame is scheduled yet.
      await tester.pump(Duration.zero);

      expect(find.text('75%'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('with no settings slot the settings button is absent', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);

      expect(find.byIcon(Icons.tune), findsNothing);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('the settings button opens the sheet the slot built', (
      tester,
    ) async {
      await pumpViewer(
        tester,
        slots: ViewerSlots(
          settingsSheet: (context, controller) =>
              const Text('settings sheet body'),
        ),
      );
      await showChrome(tester);

      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      expect(find.text('settings sheet body'), findsOneWidget);
    });

    testWidgets('with a contents sheet the contents button opens it', (
      tester,
    ) async {
      await pumpViewer(
        tester,
        slots: ViewerSlots(
          contentsSheet: (context, controller) =>
              const Text('contents sheet body'),
        ),
      );
      await showChrome(tester);

      await tester.tap(find.byIcon(Icons.list));
      await tester.pumpAndSettle();

      expect(find.text('contents sheet body'), findsOneWidget);
    });

    testWidgets('with a page dock the contents button shows the dock and '
        'never builds the sheet', (tester) async {
      var sheetBuilds = 0;

      await pumpViewer(
        tester,
        slots: ViewerSlots(
          contentsSheet: (context, controller) {
            sheetBuilds++;
            return const Text('contents sheet body');
          },
          pageDock: (context, dismiss) =>
              TextButton(onPressed: dismiss, child: const Text('dock')),
        ),
      );
      await showChrome(tester);

      await tester.tap(find.byIcon(Icons.list));
      await tester.pump();

      expect(find.text('dock'), findsOneWidget);
      expect(sheetBuilds, 0);

      await tester.tap(find.text('dock'));
      await tester.pump();

      expect(find.text('dock'), findsNothing);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('with neither contents slot there is no contents button', (
      tester,
    ) async {
      await pumpViewer(tester);
      await showChrome(tester);

      expect(find.byIcon(Icons.list), findsNothing);

      await tester.pump(const Duration(seconds: 5));
    });
  });
}
