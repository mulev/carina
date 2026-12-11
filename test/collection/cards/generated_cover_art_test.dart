import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GeneratedCoverArt', () {
    Future<void> pumpArt(
      WidgetTester tester,
      String title, {
      CarinaColorScheme colors = CarinaColorScheme.light,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 60,
              height: 80,
              child: GeneratedCoverArt(
                title: title,
                width: 60,
                height: 80,
                colors: colors,
              ),
            ),
          ),
        ),
      ),
    );

    Color backgroundOf(WidgetTester tester) {
      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(GeneratedCoverArt),
          matching: find.byType(DecoratedBox),
        ),
      );
      return (box.decoration as BoxDecoration).color!;
    }

    Text glyphOf(WidgetTester tester) => tester.widget<Text>(
      find.descendant(
        of: find.byType(GeneratedCoverArt),
        matching: find.byType(Text),
      ),
    );

    /// WCAG 2.1 contrast ratio, written out here rather than imported: an
    /// assertion that calls the production helper proves nothing about it.
    double contrastRatio(Color a, Color b) {
      final first = a.computeLuminance();
      final second = b.computeLuminance();
      final lighter = first > second ? first : second;
      final darker = first > second ? second : first;
      return (lighter + 0.05) / (darker + 0.05);
    }

    testWidgets('the same title draws the same colour', (tester) async {
      await pumpArt(tester, 'Pride and Prejudice');
      final first = backgroundOf(tester);

      await pumpArt(tester, 'Pride and Prejudice');

      expect(backgroundOf(tester), first);
    });

    testWidgets('different titles draw different colours', (tester) async {
      await pumpArt(tester, 'Pride and Prejudice');
      final first = backgroundOf(tester);

      // An arbitrary pair — both hues are the hash mod 360, so any
      // non-colliding second title does the same job.
      await pumpArt(tester, 'Moby-Dick');

      expect(backgroundOf(tester), isNot(first));
    });

    testWidgets('a one-word title draws one initial', (tester) async {
      await pumpArt(tester, 'Ulysses');

      expect(glyphOf(tester).data, 'U');
    });

    testWidgets('an empty title still draws the box', (tester) async {
      await pumpArt(tester, '');

      expect(tester.takeException(), isNull);
      expect(glyphOf(tester).data, '');
      expect(
        tester.getSize(find.byType(GeneratedCoverArt)),
        const Size(60, 80),
      );
    });

    testWidgets('a whitespace-only title still draws the box', (tester) async {
      await pumpArt(tester, '   ');

      expect(tester.takeException(), isNull);
      expect(glyphOf(tester).data, '');
      expect(
        tester.getSize(find.byType(GeneratedCoverArt)),
        const Size(60, 80),
      );
    });

    testWidgets('initials are uppercase and at most two', (tester) async {
      await pumpArt(tester, 'pride and prejudice');

      final data = glyphOf(tester).data!;
      expect(data, 'PA');
      expect(data.runes.length, lessThanOrEqualTo(2));
      expect(data, data.toUpperCase());
    });

    testWidgets('punctuation is not a word', (tester) async {
      await pumpArt(tester, '— the odyssey');

      expect(glyphOf(tester).data, 'TO');
    });

    testWidgets('contrast clears 4.5:1 in every scheme', (tester) async {
      for (final colors in [
        CarinaColorScheme.light,
        CarinaColorScheme.dark,
        CarinaColorScheme.sepia,
      ]) {
        for (var i = 0; i < 24; i++) {
          await pumpArt(tester, 'Title $i', colors: colors);

          final glyphColor = glyphOf(tester).style!.color!;
          expect(
            contrastRatio(glyphColor, backgroundOf(tester)),
            greaterThanOrEqualTo(4.5),
            reason: 'Title $i',
          );
        }
      }
    });

    testWidgets('the art is decorative', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpArt(tester, 'Pride and Prejudice');

      expect(find.bySemanticsLabel('PP'), findsNothing);
      handle.dispose();
    });
  });
}
