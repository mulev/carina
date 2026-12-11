// Ported from fablum's
// `test/features/reader/controllers/reader_overlay_controller_test.dart` — all
// 20 cases. `holdForReadAloud = true` becomes `addHold(#transport)` and
// `holdForNote = true` becomes `addHold(#note)`; every assertion is the
// donor's, including the three that pin the two-independent-holds defect.
import 'package:carina/viewer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ViewerChromeController controller;
  var stateChangeCount = 0;

  setUp(() {
    stateChangeCount = 0;
    controller = ViewerChromeController(
      onStateChanged: () => stateChangeCount++,
    );
  });

  tearDown(() => controller.dispose());

  group('visibility', () {
    test('starts hidden', () {
      expect(controller.isVisible, isFalse);
    });

    test('toggle shows the chrome when hidden', () {
      controller.toggle();

      expect(controller.isVisible, isTrue);
      expect(stateChangeCount, greaterThan(0));
    });

    test('toggle hides the chrome when visible', () {
      controller.toggle();
      stateChangeCount = 0;

      controller.toggle();

      expect(controller.isVisible, isFalse);
      expect(stateChangeCount, 1);
    });

    test('show is a no-op when already visible', () {
      controller.toggle();
      stateChangeCount = 0;

      controller.show();

      expect(stateChangeCount, 0);
    });

    test('hide is a no-op when already hidden', () {
      controller.hide();

      expect(stateChangeCount, 0);
    });

    testWidgets('toggle blocks taps until the next frame', (tester) async {
      controller.toggle();

      expect(controller.canAcceptTaps, isFalse);

      tester.binding.scheduleFrame();
      await tester.pump();

      expect(stateChangeCount, greaterThan(1));
      // Showing the bars starts the 5-second countdown, and the binding
      // refuses to leave a timer pending. tearDown owns the disposal.
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('content tap', () {
    testWidgets('a single tap toggles the chrome', (tester) async {
      controller.handleTap();

      expect(controller.isVisible, isTrue);
      expect(stateChangeCount, 1);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a repeat tap inside the window is swallowed', (tester) async {
      // handleTap takes no position, so the window is time-only: a tap inside
      // it is dropped however far it lands from the one before.
      controller
        ..handleTap()
        ..handleTap();

      expect(controller.isVisible, isTrue);
      expect(stateChangeCount, 1);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a tap after the window toggles again', (tester) async {
      controller.handleTap();

      // The window is measured against the wall clock, so leaving it takes
      // real elapsed time — a pumped duration would not move it.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 350)),
      );
      controller.handleTap();

      expect(controller.isVisible, isFalse);
    });
  });

  group('auto-hide timer', () {
    testWidgets('hides the chrome after 5 seconds', (tester) async {
      controller.toggle();
      expect(controller.isVisible, isTrue);

      await tester.pump(const Duration(seconds: 5));

      expect(controller.isVisible, isFalse);
    });

    testWidgets('resetAutoHideTimer restarts the countdown', (tester) async {
      controller.toggle();

      await tester.pump(const Duration(seconds: 3));
      controller.resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 3));
      expect(controller.isVisible, isTrue);

      await tester.pump(const Duration(seconds: 2));
      expect(controller.isVisible, isFalse);
    });

    testWidgets('does not auto-hide when hidden', (tester) async {
      controller.resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 5));

      expect(controller.isVisible, isFalse);
    });

    testWidgets('dispose cancels the pending countdown', (tester) async {
      // Its own controller: the shared one is disposed in tearDown, and a
      // ValueNotifier disposed twice throws.
      final own = ViewerChromeController(onStateChanged: () {})
        ..toggle()
        ..dispose();

      await tester.pump(const Duration(seconds: 5));

      expect(own.isVisible, isTrue);
    });
  });

  group('holds', () {
    testWidgets('a hold prevents auto-hide', (tester) async {
      controller
        ..addHold(#transport)
        ..toggle();

      await tester.pump(const Duration(seconds: 10));

      expect(controller.isVisible, isTrue);
    });

    testWidgets('resetAutoHideTimer is a no-op while held', (tester) async {
      controller
        ..toggle()
        ..addHold(#transport)
        ..resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 10));

      expect(controller.isVisible, isTrue);
    });

    testWidgets('auto-hide resumes once the hold is released', (tester) async {
      controller
        ..addHold(#transport)
        ..toggle();

      await tester.pump(const Duration(seconds: 10));
      expect(controller.isVisible, isTrue);

      controller
        ..removeHold(#transport)
        ..resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 5));
      expect(controller.isVisible, isFalse);
    });

    testWidgets('a hold taken after the timer started stops it firing', (
      tester,
    ) async {
      controller.toggle();

      await tester.pump(const Duration(seconds: 2));
      controller.addHold(#transport);

      await tester.pump(const Duration(seconds: 5));
      expect(controller.isVisible, isTrue);
    });

    testWidgets('releasing the transport hold does not release a standing '
        'note', (tester) async {
      // The defect this pins: suppression used to be one bool with two
      // writers, and the transport listener re-wrote it on every
      // notification. A notification that arrived while a note stood released
      // the note's hold and re-armed the timer, so the bars hid under the card
      // and the hide banked a lesson nobody answered.
      controller
        ..addHold(#note)
        ..addHold(#transport)
        ..toggle()
        ..removeHold(#transport)
        ..resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 10));

      expect(controller.isVisible, isTrue);
      expect(controller.autoHideSuppressed, isTrue);
    });

    testWidgets('the note releasing leaves the transport holding', (
      tester,
    ) async {
      controller
        ..addHold(#note)
        ..addHold(#transport)
        ..toggle()
        ..removeHold(#note)
        ..resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 10));

      expect(controller.isVisible, isTrue);
    });

    testWidgets('both holds released lets the bars go', (tester) async {
      controller
        ..addHold(#note)
        ..addHold(#transport)
        ..toggle()
        ..removeHold(#note)
        ..removeHold(#transport)
        ..resetAutoHideTimer();

      await tester.pump(const Duration(seconds: 5));

      expect(controller.isVisible, isFalse);
    });
  });

  group('chromeVisible', () {
    test('starts false on a fresh controller', () {
      expect(controller.chromeVisible.value, isFalse);
    });

    test('toggle drives it, and back', () {
      controller.toggle();
      expect(controller.chromeVisible.value, isTrue);

      controller.toggle();
      expect(controller.chromeVisible.value, isFalse);
    });

    test('show drives it true and notifies once', () {
      var notifications = 0;
      controller.chromeVisible.addListener(() => notifications++);

      controller.show();
      expect(controller.chromeVisible.value, isTrue);

      // Already visible: show delegates to nothing, so the notifier is silent.
      controller.show();
      expect(notifications, 1);
    });

    test('hide drives it false and notifies once', () {
      controller.show();
      var notifications = 0;
      controller.chromeVisible.addListener(() => notifications++);

      controller.hide();
      expect(controller.chromeVisible.value, isFalse);

      controller.hide();
      expect(notifications, 1);
    });

    test('one notification per change', () {
      var notifications = 0;
      controller.chromeVisible.addListener(() => notifications++);

      controller
        ..toggle()
        ..toggle()
        ..toggle();

      expect(notifications, 3);
    });

    testWidgets('the auto-hide timer firing drives it false', (tester) async {
      // The assignment site a list of show/hide/toggle misses: without one
      // private setter behind all of them, the notifier would still say true
      // here while the bars are gone.
      controller.toggle();
      expect(controller.chromeVisible.value, isTrue);

      await tester.pump(const Duration(seconds: 5));

      expect(controller.chromeVisible.value, isFalse);
    });

    test('dispose disposes the notifier', () {
      // Its own controller, deliberately outside the shared tearDown: a
      // ValueNotifier disposed twice throws.
      final own = ViewerChromeController(onStateChanged: () {})..dispose();

      expect(() => own.chromeVisible.addListener(() {}), throwsFlutterError);
    });
  });
}
