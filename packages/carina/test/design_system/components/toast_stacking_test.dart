import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    CarinaToastController.instance.value = 0;
    CarinaBottomDock.instance.value = 0;
  });

  Widget app(void Function(BuildContext) fire) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Builder(
      builder: (ctx) => Scaffold(
        body: ElevatedButton(
          onPressed: () => fire(ctx),
          child: const Text('show'),
        ),
      ),
    ),
  );

  /// Fires two toasts at once, both long enough to outlive the case.
  void twoToasts(BuildContext ctx, {required Duration first}) {
    CarinaToast.show(ctx, message: 'First', duration: first);
    CarinaToast.show(
      ctx,
      message: 'Second',
      duration: const Duration(seconds: 5),
    );
  }

  /// The toast card — the only [Material] above the message text.
  Finder card(String message) => find
      .ancestor(of: find.text(message), matching: find.byType(Material))
      .first;

  /// Taps the surface's button and pumps past the 220ms entry animation, so
  /// the measured geometry is the settled position rather than a slide frame.
  Future<void> showToasts(WidgetTester tester) async {
    await tester.tap(find.text('show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Runs every live toast out so the singletons go back to zero.
  Future<void> drain(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
  }

  group('CarinaToast stacking', () {
    testWidgets('shows both toasts when two are fired at once', (tester) async {
      await tester.pumpWidget(
        app((ctx) => twoToasts(ctx, first: const Duration(seconds: 5))),
      );
      await showToasts(tester);

      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);

      await drain(tester);
    });

    testWidgets('the second toast stacks above the first', (tester) async {
      await tester.pumpWidget(
        app((ctx) => twoToasts(ctx, first: const Duration(seconds: 5))),
      );
      await showToasts(tester);

      expect(
        tester.getTopLeft(find.text('Second')).dy,
        lessThan(tester.getTopLeft(find.text('First')).dy),
      );

      await drain(tester);
    });

    testWidgets('the controller reflects the combined height of two', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          (ctx) => CarinaToast.show(
            ctx,
            message: 'Solo',
            duration: const Duration(seconds: 1),
          ),
        ),
      );
      await showToasts(tester);
      final single = CarinaToastController.instance.value;
      expect(single, greaterThan(0));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(CarinaToastController.instance.value, 0);

      await tester.pumpWidget(
        app((ctx) => twoToasts(ctx, first: const Duration(seconds: 5))),
      );
      await showToasts(tester);

      expect(CarinaToastController.instance.value, greaterThan(single));

      await drain(tester);
    });

    testWidgets('dismissing one toast does not remove the other', (
      tester,
    ) async {
      await tester.pumpWidget(
        app((ctx) => twoToasts(ctx, first: const Duration(milliseconds: 500))),
      );
      await tester.tap(find.text('show'));
      await tester.pump();
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.text('First'), findsNothing);
      expect(find.text('Second'), findsOneWidget);
      expect(CarinaToastController.instance.value, greaterThan(0));

      await drain(tester);
      expect(CarinaToastController.instance.value, 0);
    });
  });

  group('CarinaToast over a bottom dock', () {
    testWidgets('a non-zero dock sits the toast that much higher', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          (ctx) => CarinaToast.show(
            ctx,
            message: 'Solo',
            duration: const Duration(milliseconds: 500),
          ),
        ),
      );

      await showToasts(tester);
      final withoutDock = tester.getBottomLeft(card('Solo')).dy;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(find.text('Solo'), findsNothing);

      CarinaBottomDock.instance.value = 40;
      await showToasts(tester);

      // The published number itself, not an approximation of it.
      expect(withoutDock - tester.getBottomLeft(card('Solo')).dy, 40);

      await drain(tester);
    });

    testWidgets('a dock that grows while the toast is up moves the toast', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          (ctx) => CarinaToast.show(
            ctx,
            message: 'Solo',
            duration: const Duration(seconds: 5),
          ),
        ),
      );
      await showToasts(tester);
      final before = tester.getBottomLeft(card('Solo')).dy;

      CarinaBottomDock.instance.value = 40;
      await tester.pump(); // the reposition is not animated

      expect(before - tester.getBottomLeft(card('Solo')).dy, 40);

      await drain(tester);
    });

    testWidgets('stacked toasts keep their gaps above the dock', (
      tester,
    ) async {
      CarinaBottomDock.instance.value = 40;
      await tester.pumpWidget(
        app((ctx) => twoToasts(ctx, first: const Duration(seconds: 5))),
      );
      await showToasts(tester);

      // The dock lifts the base, so the stack moves as a block: the gap
      // between the two cards is unchanged.
      expect(
        tester.getTopLeft(card('First')).dy -
            tester.getBottomLeft(card('Second')).dy,
        CarinaSpacing.sm,
      );

      await drain(tester);
    });

    testWidgets('a zero dock reproduces the undocked geometry exactly', (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          (ctx) => CarinaToast.show(
            ctx,
            message: 'Solo',
            duration: const Duration(seconds: 5),
          ),
        ),
      );
      await showToasts(tester);

      final window = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        tester.getBottomLeft(card('Solo')).dy,
        window.height - CarinaSpacing.lg,
      );

      await drain(tester);
    });

    testWidgets('takes the larger of the system inset and the dock, never '
        'the sum', (tester) async {
      // 144 physical ÷ 3 = 48 logical.
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(bottom: 144);
      addTearDown(tester.view.reset);
      CarinaBottomDock.instance.value = 100;

      await tester.pumpWidget(
        app(
          (ctx) => CarinaToast.show(
            ctx,
            message: 'Solo',
            duration: const Duration(seconds: 5),
          ),
        ),
      );
      await showToasts(tester);

      // A docked bar's published height already spans the system inset it
      // paints through, so summing them counts that inset twice.
      final window = tester.view.physicalSize / tester.view.devicePixelRatio;
      expect(
        window.height - tester.getBottomLeft(card('Solo')).dy,
        100 + CarinaSpacing.lg,
      );

      await drain(tester);
    });
  });
}
