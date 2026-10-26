import 'dart:io';

import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'guidance_note_test_harness.dart';

void main() {
  group('GuidanceNote — structural prohibitions', () {
    testWidgets('renders no scrim and blocks no tap outside itself', (
      tester,
    ) async {
      useScreen(tester, phone);
      var background = 0;
      await tester.pumpWidget(
        wrapNote(
          buildNote(target: bleedTarget),
          onBackgroundTap: () => background++,
        ),
      );
      await tester.pumpAndSettle();

      // MaterialApp's own route contributes a barrier, so the claim is about
      // the note's subtree: it adds none of its own.
      expect(
        find.descendant(
          of: find.byType(GuidanceNote),
          matching: find.byType(ModalBarrier),
        ),
        findsNothing,
      );

      // A point far from both the card and the target still reaches whatever
      // is underneath the note.
      await tester.tapAt(const Offset(40, 80));
      await tester.pump();
      expect(background, 1);
    });

    testWidgets('stays inside the screen minus its obstructions', (
      tester,
    ) async {
      useScreen(tester, phone);
      const obstructions = EdgeInsets.only(bottom: 120);
      await tester.pumpWidget(
        wrapNote(
          buildNote(
            target: const Rect.fromLTWH(200, 690, 100, 40),
            obstructions: obstructions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final finder in [
        find.text(noteMessage),
        find.byKey(GuidanceNote.cardKey),
      ].where((f) => f.evaluate().isNotEmpty)) {
        final rect = tester.getRect(finder);
        expect(rect.bottom, lessThanOrEqualTo(844 - obstructions.bottom));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(390));
      }
    });

    test('carries no navigation, playback or sequencing API', () {
      final source = File(
        'lib/src/guidance/note/guidance_note.dart',
      ).readAsStringSync();

      // A note that cannot move the user, cannot be a step in a sequence, and
      // cannot drive playback is enforced by the absence of these, not by a
      // convention someone has to remember.
      for (final banned in const [
        'Navigator',
        'onNavigate',
        'onSeek',
        'Controller',
        'ModalBarrier',
        'chevron',
        'stepIndex',
      ]) {
        expect(
          source.contains(banned),
          isFalse,
          reason: 'guidance_note.dart mentions "$banned"',
        );
      }
    });
  });

  group('GuidanceNote — accessibility and motion', () {
    testWidgets('announces itself as a live region', (tester) async {
      useScreen(tester, phone);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wrapNote(buildNote()));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.bySemanticsLabel(noteMessage)),
        containsSemantics(label: noteMessage, isLiveRegion: true),
      );

      handle.dispose();
    });

    testWidgets('fades in when animations are allowed', (tester) async {
      useScreen(tester, phone);
      await tester.pumpWidget(wrapNote(buildNote()));
      await tester.pump();

      final opacity = tester.widget<Opacity>(find.byKey(GuidanceNote.fadeKey));
      expect(opacity.opacity, lessThan(1));

      await tester.pumpAndSettle();
      expect(
        tester.widget<Opacity>(find.byKey(GuidanceNote.fadeKey)).opacity,
        1,
      );
    });

    testWidgets('appears at full opacity with reduced motion on', (
      tester,
    ) async {
      useScreen(tester, phone);
      await tester.pumpWidget(wrapNote(buildNote(), reduceMotion: true));
      await tester.pump();

      expect(find.byKey(GuidanceNote.fadeKey), findsNothing);
      expect(find.text(noteMessage), findsOneWidget);
    });
  });

  group('GuidanceNote — one form', () {
    testWidgets('keeps the card across a screen change', (tester) async {
      useScreen(tester, phone);
      const target = Rect.fromLTWH(100, 300, 190, 40);
      await tester.pumpWidget(wrapNote(buildNote(target: target)));
      await tester.pumpAndSettle();

      expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);

      tester.view.physicalSize = tabletLandscape;
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(GuidanceNote.cardKey));
      expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(tabletLandscape.width));
      expect(card.bottom, lessThanOrEqualTo(tabletLandscape.height));
    });

    testWidgets('a 44pt control on a 393pt screen gets the card', (
      tester,
    ) async {
      useScreen(tester, phone393);
      // Left edge, centred, right edge. The widest gutter beside a 44pt
      // control is minimised at the centre and still measures 174.5pt, which
      // is what made fablum's deleted probe answer "marginalia" for every tip
      // in the product. Carina ships one form, so every position gets a card.
      for (final left in const [0.0, 174.5, 349.0]) {
        await tester.pumpWidget(
          wrapNote(buildNote(target: Rect.fromLTWH(left, 400, 44, 44))),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(GuidanceNote.cardKey), findsOneWidget);
      }
    });
  });
}
