import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// A surface whose one button opens the menu at the button's own rect.
  Widget surface({
    required List<Widget> children,
    double? width,
    void Function(VoidCallback dismiss)? captureDismiss,
  }) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            final box = context.findRenderObject()! as RenderBox;
            final dismiss = CarinaFilterMenu.show(
              context: context,
              buttonPosition: box.localToGlobal(Offset.zero) & box.size,
              width: width,
              children: children,
            );
            captureDismiss?.call(dismiss);
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );

  List<Widget> oneSection() => [
    const CarinaFilterSection(label: 'Language', child: Text('dial here')),
  ];

  Future<void> openMenu(WidgetTester tester, Widget app) async {
    await tester.pumpWidget(app);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  group('CarinaFilterMenu.show', () {
    testWidgets('returns a callback that removes the card', (tester) async {
      late VoidCallback dismiss;
      await openMenu(
        tester,
        surface(
          children: oneSection(),
          captureDismiss: (callback) => dismiss = callback,
        ),
      );
      expect(find.byType(CarinaFilterMenu), findsOneWidget);

      dismiss();
      await tester.pumpAndSettle();

      expect(find.byType(CarinaFilterMenu), findsNothing);
    });

    testWidgets('a tap on the barrier dismisses the card', (tester) async {
      await openMenu(tester, surface(children: oneSection()));
      expect(find.byType(CarinaFilterMenu), findsOneWidget);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(CarinaFilterMenu), findsNothing);
    });

    testWidgets('the card is at least 200pt wide', (tester) async {
      await openMenu(
        tester,
        surface(
          children: const [
            CarinaFilterSection(label: 'X', child: SizedBox.shrink()),
          ],
        ),
      );

      expect(
        tester.getSize(find.byType(CarinaFilterMenu)).width,
        greaterThanOrEqualTo(200),
      );
    });

    testWidgets('an explicit width lets the card host a scroll view', (
      tester,
    ) async {
      await openMenu(
        tester,
        surface(
          width: 320,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView(
                shrinkWrap: true,
                children: const [Text('a'), Text('b')],
              ),
            ),
          ],
        ),
      );

      // A viewport has no intrinsic width to measure, so the card takes the
      // one it was given: 320 plus CarinaSpacing.md either side.
      expect(tester.getSize(find.byType(CarinaFilterMenu)).width, 344);
      expect(find.text('a'), findsOneWidget);
    });

    testWidgets('a dialog opened from the card is answerable above it', (
      tester,
    ) async {
      var confirmed = false;
      await openMenu(
        tester,
        surface(
          children: [
            Builder(
              builder: (cardContext) => TextButton(
                onPressed: () async {
                  confirmed =
                      await showDialog<bool>(
                        context: cardContext,
                        builder: (_) => AlertDialog(
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(cardContext).pop(true),
                              child: const Text('Confirm'),
                            ),
                          ],
                        ),
                      ) ??
                      false;
                },
                child: const Text('Remove'),
              ),
            ),
          ],
        ),
      );

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      // The card is a route, so the dialog stacks above it rather than under
      // it, taking the taps meant for it.
      expect(confirmed, isTrue);
    });
  });

  group('CarinaFilterMenu.show — placement', () {
    // 800x600 is the default test surface. The card is 224pt wide with these
    // children: the 200pt minimum plus CarinaSpacing.md either side.
    Future<Rect> openMenuFor(
      WidgetTester tester, {
      required Rect button,
      required TextDirection direction,
    }) async {
      late Rect anchored;
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          // builder wraps the Navigator, so the Overlay the card is pushed
          // into inherits the direction too — `home` alone would not reach it.
          builder: (context, child) =>
              Directionality(textDirection: direction, child: child!),
          home: Scaffold(
            body: Stack(
              children: [
                Positioned(
                  left: button.left,
                  top: button.top,
                  width: button.width,
                  height: button.height,
                  child: Builder(
                    builder: (context) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        final box = context.findRenderObject()! as RenderBox;
                        anchored = box.localToGlobal(Offset.zero) & box.size;
                        CarinaFilterMenu.show(
                          context: context,
                          buttonPosition: anchored,
                          children: oneSection(),
                        );
                      },
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tapAt(button.center);
      await tester.pumpAndSettle();
      expect(
        anchored,
        button,
        reason: 'the button must sit where the case says',
      );
      return tester.getRect(find.byType(CarinaFilterMenu));
    }

    testWidgets('RTL: a left-edge button keeps the whole card on screen', (
      tester,
    ) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(16, 60, 44, 44),
        direction: TextDirection.rtl,
      );

      // Trailing-aligned without a clamp this is left -164: 60 - 224.
      expect(rect.left, 8);
      expect(rect.right, lessThanOrEqualTo(792));
      expect(rect.top, 108); // 60 + 44 + CarinaSpacing.xs
    });

    testWidgets('LTR: a right-edge button still right-aligns to the button', (
      tester,
    ) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 60, 44, 44),
        direction: TextDirection.ltr,
      );

      expect(rect.right, 784); // buttonPosition.right, untouched
      expect(rect.top, 108);
      expect(rect.width, greaterThanOrEqualTo(200));
    });

    testWidgets('RTL: a right-edge button is not clamped either', (
      tester,
    ) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 60, 44, 44),
        direction: TextDirection.rtl,
      );

      expect(rect.right, 784);
      expect(rect.left, greaterThanOrEqualTo(8));
    });

    testWidgets('LTR: a left-edge button is clamped too', (tester) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(16, 60, 44, 44),
        direction: TextDirection.ltr,
      );

      // The clamp follows the geometry, not the text direction.
      expect(rect.left, 8);
    });

    testWidgets('a button low on the screen opens the card above it', (
      tester,
    ) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 540, 44, 44),
        direction: TextDirection.ltr,
      );

      expect(rect.bottom, 536); // buttonPosition.top - CarinaSpacing.xs
      expect(rect.top, greaterThanOrEqualTo(8));
      expect(rect.right, 784);
    });

    testWidgets('a tap on the card itself leaves it open', (tester) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 60, 44, 44),
        direction: TextDirection.ltr,
      );

      // Inside the card, on its own padding: a tap here is the reader missing
      // a control, not asking for the menu to go away.
      await tester.tapAt(Offset(rect.left + 4, rect.bottom - 4));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaFilterMenu), findsOneWidget);

      await tester.tapAt(const Offset(20, 500));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaFilterMenu), findsNothing);
    });

    testWidgets('a window that shrinks under an open card moves it back on '
        'screen', (tester) async {
      await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 60, 44, 44),
        direction: TextDirection.ltr,
      );

      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();

      final moved = tester.getRect(find.byType(CarinaFilterMenu));
      expect(moved.right, lessThanOrEqualTo(392));
      expect(moved.left, greaterThanOrEqualTo(8));
    });

    testWidgets('an app rebuild leaves the card hanging off its button', (
      tester,
    ) async {
      final rect = await openMenuFor(
        tester,
        button: const Rect.fromLTWH(740, 60, 44, 44),
        direction: TextDirection.ltr,
      );

      // A theme change rebuilds the app around the open route, which rebuilds
      // the card's page and hands its layout a second delegate. The anchor is
      // the route's own, so nothing moves.
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.dark(),
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.ltr, child: child!),
          home: const Scaffold(body: SizedBox.expand()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(CarinaFilterMenu)), rect);
    });
  });
}
