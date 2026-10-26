// Ported from fablum's opds_book_description_test.dart. The donor parsed the
// markup with an XML package; carina walks the tag subset descriptions are
// written in, so the cases are the same and the dependency is not.
import 'package:carina/catalog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  Future<void> pumpDescription(
    WidgetTester tester, {
    String? markup,
    String? text,
    Set<String> linkTitles = const {},
    RecordingLauncher? launcher,
  }) => pumpChrome(
    tester,
    CatalogItemDescription(
      markup: markup,
      text: text,
      linkTitles: linkTitles,
      launch: (launcher ?? RecordingLauncher()).call,
    ),
  );

  String textOf(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((widget) => widget.textSpan?.toPlainText() ?? widget.data ?? '')
      .join('\n');

  testWidgets('a source that sent nothing draws nothing', (tester) async {
    await pumpDescription(tester);

    expect(find.byType(Text), findsNothing);
  });

  testWidgets('plain text breaks into paragraphs on a blank line', (
    tester,
  ) async {
    await pumpDescription(tester, text: 'First one.\n\nSecond one.');

    expect(find.textContaining('First one.'), findsOneWidget);
    expect(find.textContaining('Second one.'), findsOneWidget);
  });

  testWidgets('markup paragraphs become paragraphs', (tester) async {
    await pumpDescription(tester, markup: '<p>First one.</p><p>Second.</p>');

    expect(find.textContaining('First one.'), findsOneWidget);
    expect(find.textContaining('Second.'), findsOneWidget);
  });

  testWidgets('a line break ends a paragraph too', (tester) async {
    await pumpDescription(tester, markup: 'First one.<br/>Second.');

    expect(find.textContaining('First one.'), findsOneWidget);
    expect(find.textContaining('Second.'), findsOneWidget);
  });

  testWidgets('an element carina does not know contributes its own text', (
    tester,
  ) async {
    await pumpDescription(
      tester,
      markup: '<p><strong>Series:</strong> La Comédie humaine</p>',
    );

    expect(textOf(tester), contains('Series: La Comédie humaine'));
  });

  testWidgets('the five entities a description carries are decoded', (
    tester,
  ) async {
    await pumpDescription(
      tester,
      markup: '<p>Salt &amp; pepper &#8212; &quot;quoted&quot;</p>',
    );

    expect(textOf(tester), contains('Salt & pepper — "quoted"'));
  });

  testWidgets('a linked run opens the address the source wrote', (
    tester,
  ) async {
    final launcher = RecordingLauncher();
    await pumpDescription(
      tester,
      markup: '<p>See <a href="https://source.test/more">more</a>.</p>',
      launcher: launcher,
    );

    final span = tester.widget<Text>(find.byType(Text)).textSpan! as TextSpan;
    final link = span.children!.firstWhere(
      (child) => (child as TextSpan).recognizer != null,
    );
    (link as TextSpan).recognizer!.addPointer(
      const PointerDownEvent(position: Offset(10, 10)),
    );
    await tester.pump();
    (link.recognizer! as TapGestureRecognizer).onTap!();
    await tester.pump();

    expect(launcher.opened.single.toString(), 'https://source.test/more');
  });

  testWidgets('a paragraph that only repeats a link title is dropped', (
    tester,
  ) async {
    await pumpDescription(
      tester,
      markup:
          '<p>Something to read.</p>'
          '<p><strong>Series:</strong>Book 42 in the series</p>',
      linkTitles: const {'Book 42 in the series…'},
    );

    expect(textOf(tester), contains('Something to read.'));
    expect(textOf(tester), isNot(contains('Book 42')));
  });

  testWidgets('markup nobody can read falls back to nothing drawn', (
    tester,
  ) async {
    await pumpDescription(tester, markup: '<<<>');

    expect(tester.takeException(), isNull);
  });

  testWidgets('the description is one read-only region', (tester) async {
    await pumpDescription(tester, text: 'Something to read.');

    expect(
      tester.getSemantics(find.byType(CatalogItemDescription)),
      containsSemantics(hasImplicitScrolling: false),
    );
  });
}
