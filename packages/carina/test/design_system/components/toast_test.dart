import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => CarinaToastController.instance.value = 0);

  Widget app(
    void Function(BuildContext) fire, {
    Brightness brightness = Brightness.light,
  }) => MaterialApp(
    theme: brightness == Brightness.dark
        ? CarinaTheme.dark()
        : CarinaTheme.light(),
    home: Builder(
      builder: (ctx) => Scaffold(
        body: ElevatedButton(
          onPressed: () => fire(ctx),
          child: const Text('show'),
        ),
      ),
    ),
  );

  /// Mounts a surface whose button calls [fire], taps it, and pumps one frame.
  Future<void> fireToast(
    WidgetTester tester,
    void Function(BuildContext) fire, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(app(fire, brightness: brightness));
    await tester.tap(find.text('show'));
    await tester.pump();
  }

  group('CarinaToast.show', () {
    testWidgets('displays the message text', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(ctx, message: 'Hello World'),
      );

      expect(find.text('Hello World'), findsOneWidget);
    });

    testWidgets('shows the action label when an action is provided', (
      tester,
    ) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(
          ctx,
          message: 'Hello',
          action: SnackBarAction(label: 'Open', onPressed: () {}),
        ),
      );

      expect(find.text('Open'), findsOneWidget);
      expect(find.byKey(CarinaToastCard.actionKey), findsOneWidget);
    });

    testWidgets('tapping the action dismisses the toast and runs it', (
      tester,
    ) async {
      var pressed = false;
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(
          ctx,
          message: 'Hello',
          action: SnackBarAction(
            label: 'Open',
            onPressed: () => pressed = true,
          ),
          duration: const Duration(seconds: 5),
        ),
      );

      await tester.tap(find.byKey(CarinaToastCard.actionKey));
      await tester.pump();

      expect(pressed, isTrue);
      expect(find.text('Hello'), findsNothing);
      expect(CarinaToastController.instance.value, 0);
    });

    testWidgets('shows no action when none is provided', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(ctx, message: 'No action'),
      );

      expect(find.byKey(CarinaToastCard.actionKey), findsNothing);
    });

    testWidgets('onTap makes the whole message a tappable link', (
      tester,
    ) async {
      var tapped = false;
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(
          ctx,
          message: 'Download complete',
          onTap: () => tapped = true,
        ),
      );

      expect(find.text('Download complete'), findsOneWidget);
      expect(find.byKey(CarinaToastCard.actionKey), findsNothing);
      await tester.tap(find.text('Download complete'));
      expect(tapped, isTrue);
    });

    testWidgets('onTap renders the message underlined in the primary', (
      tester,
    ) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(ctx, message: 'Link', onTap: () {}),
      );

      final text = tester.widget<Text>(find.text('Link'));
      expect(text.style?.color, CarinaColorScheme.light.primary);
      expect(text.style?.decoration, TextDecoration.underline);
      expect(text.textAlign, TextAlign.center);
    });

    testWidgets('a plain message is centred and not underlined', (
      tester,
    ) async {
      await fireToast(tester, (ctx) => CarinaToast.show(ctx, message: 'Plain'));

      final text = tester.widget<Text>(find.text('Plain'));
      expect(text.textAlign, TextAlign.center);
      expect(text.style?.decoration, isNot(TextDecoration.underline));
    });

    testWidgets('resets the controller to 0 on dismissal', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(
          ctx,
          message: 'Reset',
          duration: const Duration(seconds: 1),
        ),
      );
      await tester.pump(); // the measurement's post-frame callback has run

      expect(CarinaToastController.instance.value, greaterThan(0));

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(CarinaToastController.instance.value, 0);
    });

    testWidgets('auto-dismisses after its duration', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(
          ctx,
          message: 'Dismiss',
          duration: const Duration(seconds: 2),
        ),
      );
      expect(find.text('Dismiss'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.text('Dismiss'), findsNothing);
    });

    testWidgets('works in the dark theme', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.show(ctx, message: 'Dark mode'),
        brightness: Brightness.dark,
      );

      expect(find.text('Dark mode'), findsOneWidget);
    });

    testWidgets('positions the card above the view bottom inset', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 3.0;
      tester.view.padding = const FakeViewPadding(bottom: 60);
      addTearDown(tester.view.reset);

      await fireToast(tester, (ctx) => CarinaToast.show(ctx, message: 'Inset'));

      final positioned = tester.widget<Positioned>(
        find
            .ancestor(of: find.text('Inset'), matching: find.byType(Positioned))
            .first,
      );
      expect(positioned.bottom, 36);
    });
  });

  group('CarinaToast.showError', () {
    testWidgets('displays the message in the destructive colour', (
      tester,
    ) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.showError(ctx, message: 'Error'),
      );

      expect(find.text('Error'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Error')).style?.color,
        CarinaColorScheme.light.destructive,
      );
    });

    testWidgets('shows no action button', (tester) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.showError(ctx, message: 'Error'),
      );

      expect(find.byKey(CarinaToastCard.actionKey), findsNothing);
    });

    testWidgets('uses the dark destructive colour in the dark theme', (
      tester,
    ) async {
      await fireToast(
        tester,
        (ctx) => CarinaToast.showError(ctx, message: 'Dark error'),
        brightness: Brightness.dark,
      );

      expect(
        tester.widget<Text>(find.text('Dark error')).style?.color,
        CarinaColorScheme.dark.destructive,
      );
    });
  });

  group('CarinaToast.showIn', () {
    testWidgets('displays the message on an explicitly supplied overlay', (
      tester,
    ) async {
      late OverlayState overlay;
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: Builder(
            builder: (ctx) {
              overlay = Overlay.of(ctx, rootOverlay: true);
              return Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      CarinaToast.showIn(overlay, message: 'From overlay'),
                  child: const Text('show'),
                ),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('show'));
      await tester.pump();

      expect(find.text('From overlay'), findsOneWidget);
    });
  });
}
