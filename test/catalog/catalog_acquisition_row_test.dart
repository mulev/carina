// Ported from fablum's opds_format_row_test.dart. The donor's media-type table
// is gone: carina asks the app what a link is, which is what the stub here
// stands in for.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  group('the size the source published', () {
    test('bytes stay bytes', () => expect(catalogLinkSize(900), '900 B'));

    test('kilobytes are rounded', () {
      expect(catalogLinkSize(561102), '548 KB');
    });

    test('megabytes keep one decimal', () {
      expect(catalogLinkSize(24836548), '23.7 MB');
    });

    test('a source that published none gets no placeholder', () {
      expect(catalogLinkSize(null), isNull);
      expect(catalogLinkSize(-1), isNull);
    });
  });

  group('the label a row reads', () {
    String appLabel(CatalogLink link) => 'App word';

    test('the source\'s own short title is a label', () {
      expect(
        catalogLinkLabel(catalogLink(href: '/1', title: 'EPUB'), appLabel),
        'EPUB',
      );
    });

    test('a title of five words is still a label', () {
      expect(
        catalogLinkLabel(
          catalogLink(href: '/1', title: 'EPUB3 for every modern reader'),
          appLabel,
        ),
        'EPUB3 for every modern reader',
      );
    });

    test('a sentence is not a label', () {
      expect(
        catalogLinkLabel(
          catalogLink(
            href: '/1',
            title: 'Download the EPUB file for your e-reader now',
          ),
          appLabel,
        ),
        'App word',
      );
    });

    test('a title ending in a full stop is not a label', () {
      expect(
        catalogLinkLabel(
          catalogLink(href: '/1', title: 'Cliquez ici.'),
          appLabel,
        ),
        'App word',
      );
    });

    test('an untitled link takes the app\'s word', () {
      expect(catalogLinkLabel(catalogLink(href: '/1'), appLabel), 'App word');
    });
  });

  testWidgets('the row draws the label and the size the source published', (
    tester,
  ) async {
    await pumpChrome(
      tester,
      CatalogAcquisitionRow(
        link: catalogLink(href: '/1.epub', title: 'EPUB', length: 561102),
        labelOf: (_) => 'App word',
      ),
    );

    expect(find.text('EPUB'), findsOneWidget);
    expect(find.text('548 KB'), findsOneWidget);
    // The other side of the opt-in: a row the app gives no kind draws no
    // glyph. `pumpChrome` puts nothing but the theme around the widget, so an
    // unscoped finder is the honest one here — any `Icon` at all is this row's.
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('the app\'s kind rides as a glyph', (tester) async {
    await pumpChrome(
      tester,
      CatalogAcquisitionRow(
        link: catalogLink(href: '/1.epub', title: 'EPUB'),
        labelOf: (_) => 'App word',
        kindOf: (_) => epubKind,
      ),
    );

    expect(find.byIcon(epubKind.icon!), findsOneWidget);
  });

  testWidgets('a row the page only names is not tappable', (tester) async {
    await pumpChrome(
      tester,
      CatalogAcquisitionRow(
        link: catalogLink(href: '/1.epub', title: 'EPUB'),
        labelOf: (_) => 'App word',
      ),
    );

    expect(find.byType(GestureDetector), findsNothing);
  });

  testWidgets('a row that acquires reports its own link', (tester) async {
    final acquired = <String>[];
    final link = catalogLink(href: '/1.epub', title: 'EPUB');
    await pumpChrome(
      tester,
      CatalogAcquisitionRow(
        link: link,
        labelOf: (_) => 'App word',
        onTap: () => acquired.add(link.href),
      ),
    );

    await tester.tap(find.text('EPUB'));
    expect(acquired, ['/1.epub']);
  });

  testWidgets('a tappable row is at least a touch target tall', (tester) async {
    await pumpChrome(
      tester,
      CatalogAcquisitionRow(
        link: catalogLink(href: '/1.epub', title: 'EPUB'),
        labelOf: (_) => 'App word',
        onTap: () {},
      ),
    );

    expect(
      tester.getSize(find.byType(CatalogAcquisitionRow)).height,
      greaterThanOrEqualTo(44),
    );
  });
}
