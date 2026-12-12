// Ported from fablum's opds_filter_pill_test.dart: the two states this widget
// draws, and the one tap that drops an answer.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';

void main() {
  testWidgets('an unanswered pill reads the question and offers a chevron', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogFilterPill(label: 'Any language', onPressed: () {}),
    );

    expect(find.text('Any language'), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('an answered pill reads the answer and offers a cross', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogFilterPill(
        label: 'Language · French',
        dropLabel: 'Any language',
        onPressed: () {},
        onDropped: () {},
      ),
    );

    expect(find.text('Language · French'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.expand_more), findsNothing);
  });

  testWidgets('tapping the pill opens its picker', (tester) async {
    var opened = 0;
    await pumpChrome(
      tester,
      CatalogFilterPill(label: 'Any language', onPressed: () => opened++),
    );

    await tester.tap(find.text('Any language'));
    expect(opened, 1);
  });

  testWidgets('tapping the cross drops the answer without opening anything', (
    tester,
  ) async {
    var dropped = 0;
    await pumpChrome(
      tester,
      CatalogFilterPill(
        label: 'Language · French',
        dropLabel: 'Any language',
        onPressed: () => fail('the cross is not the pill'),
        onDropped: () => dropped++,
      ),
    );

    await tester.tap(find.byIcon(Icons.close));
    expect(dropped, 1);
  });

  testWidgets('the cross is announced as the state it returns to', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogFilterPill(
        label: 'Language · French',
        dropLabel: 'Any language',
        onPressed: () {},
        onDropped: () {},
      ),
    );

    expect(
      tester
          .widget<InputChip>(find.byType(InputChip))
          .deleteButtonTooltipMessage,
      'Any language',
    );
  });

  testWidgets('the pill is at least a touch target tall', (tester) async {
    await pumpChrome(
      tester,
      CatalogFilterPill(label: 'Any language', onPressed: () {}),
    );

    expect(
      tester.getSize(find.byType(CatalogFilterPill)).height,
      greaterThanOrEqualTo(44),
    );
  });
}
