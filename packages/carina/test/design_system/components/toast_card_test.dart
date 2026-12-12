import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    CarinaBottomDock.instance.value = 0;
    CarinaToastController.instance.value = 0;
  });

  /// The card on its own in a bare [Stack] — no [Overlay], no
  /// [CarinaToast.show], which is what no toast-level test can do.
  Widget host({
    double bottomInset = 0,
    Duration duration = const Duration(seconds: 5),
    VoidCallback? onDismiss,
  }) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Stack(
      children: [
        CarinaToastCard(
          message: 'Hi',
          isError: false,
          duration: duration,
          bottomInset: bottomInset,
          onDismiss: onDismiss ?? () {},
        ),
      ],
    ),
  );

  double cardBottom(WidgetTester tester) => tester
      .widget<Positioned>(
        find.ancestor(of: find.text('Hi'), matching: find.byType(Positioned)),
      )
      .bottom!;

  group('CarinaToastCard', () {
    testWidgets('resolves its bottom from the larger of inset and dock', (
      tester,
    ) async {
      CarinaBottomDock.instance.value = 40;

      await tester.pumpWidget(host(bottomInset: 10));
      await tester.pump();

      // `max`, never `+`: a docked bar's published height already spans the
      // system inset it paints through.
      expect(cardBottom(tester), 40 + CarinaSpacing.lg);
    });

    testWidgets('follows a dock published while it is on screen', (
      tester,
    ) async {
      await tester.pumpWidget(host(bottomInset: 10));
      await tester.pump();
      final before = cardBottom(tester);

      CarinaBottomDock.instance.value = 40;
      await tester.pump();

      expect(cardBottom(tester) - before, 30); // 40 beats the 10pt inset
    });

    testWidgets('dispose after a dismissal removes its entry exactly once', (
      tester,
    ) async {
      var dismissals = 0;
      await tester.pumpWidget(
        host(
          duration: const Duration(milliseconds: 100),
          onDismiss: () => dismissals++,
        ),
      );
      await tester.pump(); // the post-frame measurement lands
      expect(CarinaToastController.instance.value, greaterThan(0));

      await tester.pump(const Duration(milliseconds: 100));
      expect(dismissals, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(); // the frame-safe dispatch from dispose

      expect(CarinaToastController.instance.value, 0);

      // A stale entry would push a freshly registered one up by its height.
      final probe = CarinaToastStack.instance.register();
      addTearDown(() => CarinaToastStack.instance.remove(probe));
      expect(
        CarinaToastStack.instance.bottomOffsetFor(probe, 0),
        CarinaSpacing.lg,
      );
    });
  });
}
