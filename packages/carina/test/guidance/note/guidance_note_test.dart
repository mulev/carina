import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'guidance_note_test_harness.dart';

void main() {
  group('GuidanceNote', () {
    testWidgets('renders the message, a caret and one dismiss action', (
      tester,
    ) async {
      useScreen(tester, phone);
      await tester.pumpWidget(wrapNote(buildNote(target: bleedTarget)));
      await tester.pumpAndSettle();

      expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);
      expect(find.byKey(GuidanceNote.caretKey), findsOneWidget);
      expect(find.text(noteMessage), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
    });

    testWidgets('a note pumped with no painted key still draws', (
      tester,
    ) async {
      useScreen(tester, phone);
      await tester.pumpWidget(wrapNote(buildNote()));
      await tester.pumpAndSettle();

      expect(
        tester.widget<GuidanceNote>(find.byType(GuidanceNote)).paintedKey,
        isNull,
      );
      expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);
      expect(find.text(noteMessage), findsOneWidget);
    });

    testWidgets('the dismiss action reports back and is a real button', (
      tester,
    ) async {
      useScreen(tester, phone);
      var dismissed = 0;
      await tester.pumpWidget(
        wrapNote(buildNote(target: bleedTarget, onDismiss: () => dismissed++)),
      );
      await tester.pumpAndSettle();

      final button = find.byKey(GuidanceNote.dismissKey);
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(CarinaSpacing.minTouchTarget),
      );

      await tester.tap(button);
      await tester.pump();
      expect(dismissed, 1);
    });

    testWidgets('never grows past 280pt', (tester) async {
      useScreen(tester, tabletLandscape);
      await tester.pumpWidget(
        wrapNote(buildNote(target: const Rect.fromLTWH(0, 300, 1194, 40))),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(GuidanceNote.cardKey)).width,
        lessThanOrEqualTo(280),
      );
    });

    testWidgets('reflows above the obstruction instead of behind it', (
      tester,
    ) async {
      useScreen(tester, phone);
      await tester.pumpWidget(
        wrapNote(
          buildNote(
            target: const Rect.fromLTWH(0, 700, 390, 40),
            obstructions: const EdgeInsets.only(bottom: 200),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(GuidanceNote.cardKey));
      expect(card.bottom, lessThanOrEqualTo(844 - 200));
      expect(card.top, greaterThanOrEqualTo(0));
    });

    testWidgets('points the caret at the target even when clamped', (
      tester,
    ) async {
      useScreen(tester, phone);
      // Near the right edge and crowded by the screen bottom: the card cannot
      // centre on its target, so the caret has to carry the association.
      const target = Rect.fromLTWH(300, 800, 80, 40);
      await tester.pumpWidget(wrapNote(buildNote(target: target)));
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(GuidanceNote.cardKey));
      final caret = tester.getRect(find.byKey(GuidanceNote.caretKey));

      expect(card.right, lessThanOrEqualTo(390));
      expect(caret.center.dx, closeTo(target.center.dx, 0.5));
      expect(caret.left, greaterThanOrEqualTo(card.left));
      expect(caret.right, lessThanOrEqualTo(card.right));
    });

    testWidgets('swallows the taps that land on itself', (tester) async {
      useScreen(tester, phone);
      var background = 0;
      await tester.pumpWidget(
        wrapNote(
          buildNote(target: bleedTarget),
          onBackgroundTap: () => background++,
        ),
      );
      await tester.pumpAndSettle();

      // The card's own padding must not pass a tap through to the screen
      // underneath — that would act on a control while the note still stands.
      final card = tester.getRect(find.byKey(GuidanceNote.cardKey));
      await tester.tapAt(card.topLeft + const Offset(4, 4));
      await tester.pump();

      expect(background, 0);
    });

    testWidgets('uses the elevated card tokens in light and dark', (
      tester,
    ) async {
      useScreen(tester, phone);

      for (final (theme, colors, shadows) in [
        (
          CarinaTheme.light(),
          CarinaColorScheme.light,
          CarinaShadowScheme.light,
        ),
        (CarinaTheme.dark(), CarinaColorScheme.dark, CarinaShadowScheme.dark),
      ]) {
        await tester.pumpWidget(
          wrapNote(buildNote(target: bleedTarget), theme: theme),
        );
        await tester.pumpAndSettle();

        final box = tester.widget<Container>(find.byKey(GuidanceNote.cardKey));
        final decoration = box.decoration! as BoxDecoration;
        expect(decoration.color, colors.tertiaryBackground);
        expect(decoration.borderRadius, CarinaRadii.mdAll);
        expect(decoration.boxShadow, shadows.elevated);
        expect(
          tester.widget<Text>(find.text('Got it')).style?.color,
          colors.primary,
        );
      }
    });

    testWidgets('sits beside a target with a wide gutter', (tester) async {
      // The 200pt gutter beside this target is what used to buy marginalia.
      // There is one form now, and the caret is what carries the association.
      useScreen(tester, phone);
      await tester.pumpWidget(wrapNote(buildNote(target: roomyTarget)));
      await tester.pumpAndSettle();

      final caret = tester.getRect(find.byKey(GuidanceNote.caretKey));
      expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);
      expect(caret.center.dx, closeTo(roomyTarget.center.dx, 0.5));
    });

    testWidgets('follows the target to the other side of the screen', (
      tester,
    ) async {
      useScreen(tester, phone);
      // roomyTarget mirrored: the free width is now on the right.
      const mirrored = Rect.fromLTWH(90, 300, 100, 40);
      await tester.pumpWidget(wrapNote(buildNote(target: mirrored)));
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(GuidanceNote.cardKey));
      final caret = tester.getRect(find.byKey(GuidanceNote.caretKey));
      expect(caret.center.dx, closeTo(mirrored.center.dx, 0.5));
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(phone.width));
    });
  });
}
