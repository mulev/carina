// Ported from fablum's opds_book_page_test.dart and
// opds_book_page_owned_test.dart. The donor's format preference and its two
// l10n'd button words are carina's injected seams, so they arrive as
// parameters here.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry itemWith({
    List<CatalogLink> links = const [],
    String? author = 'An author',
    String? descriptionMarkup,
    String? summary,
    String? details,
    List<CatalogSubject> subjects = const [],
  }) => catalogEntry(
    id: '1',
    title: 'An item',
    author: author,
    summary: summary,
    descriptionMarkup: descriptionMarkup,
    descriptionDetailsMarkup: details,
    subjects: subjects,
    links: links,
  );

  Future<({List<String> acquired, List<String> opened, List<String> walked})>
  pumpPage(
    WidgetTester tester, {
    required CatalogEntry entry,
    CatalogFeed? feed,
    OwnedItems? ownedItems,
    CatalogAcquirableLinks? acquirableLinks,
    CatalogPreferredLink? preferredLink,
    CatalogAcquisitionStatus status = const CatalogAcquisitionStatus(),
  }) async {
    final acquired = <String>[];
    final opened = <String>[];
    final walked = <String>[];
    await pumpChrome(
      tester,
      CatalogItemPage(
        entry: entry,
        feed: feed ?? CatalogAcquisitionController.feedOf(entry),
        sourceName: 'A source',
        ownedItems: ownedItems,
        status: status,
        labelOf: (link) => link.type ?? 'File',
        kindOf: (_) => epubKind,
        acquirableLinks: acquirableLinks,
        preferredLink: preferredLink,
        acquireLabel: 'Add to collection',
        openLabel: 'Open',
        onAcquire: (link) => acquired.add(link.href),
        onOpenOwned: (item) => opened.add(item.id),
        onNavigate: (crumb) => walked.add(crumb.url),
      ),
    );
    return (acquired: acquired, opened: opened, walked: walked);
  }

  testWidgets('the page draws the source\'s own title and author', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.epub', title: 'EPUB')],
      ),
    );

    expect(find.text('An item'), findsOneWidget);
    expect(find.text('An author'), findsOneWidget);
  });

  testWidgets('the file the page would take is named beside the cover', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.epub', title: 'EPUB', length: 561102)],
      ),
    );

    expect(find.text('EPUB'), findsOneWidget);
    expect(find.text('548 KB'), findsOneWidget);
  });

  testWidgets('the primary button carries the app\'s own word', (tester) async {
    await pumpPage(
      tester,
      entry: itemWith(links: [catalogLink(href: '/1.epub')]),
    );

    expect(find.text('Add to collection'), findsOneWidget);
  });

  testWidgets('the button acquires the link the app preferred', (tester) async {
    final recorded = await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.pdf', title: 'PDF'),
        ],
      ),
      preferredLink: (links) => links.last,
    );

    await tester.tap(find.text('Add to collection'));
    expect(recorded.acquired, ['/1.pdf']);
  });

  testWidgets('with no preference the first link the source listed wins', (
    tester,
  ) async {
    final recorded = await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.pdf', title: 'PDF'),
        ],
      ),
    );

    await tester.tap(find.text('Add to collection'));
    expect(recorded.acquired, ['/1.epub']);
  });

  testWidgets('an item the collection holds offers to open it instead', (
    tester,
  ) async {
    final lookup = FakeOwnedItemLookup()
      ..matches['1'] = ownedMatch('held', title: 'An item');
    final owned = OwnedItems(lookup.call);
    addTearDown(owned.dispose);
    await owned.refreshFor([
      itemWith(links: [catalogLink(href: '/1.epub')]),
    ]);

    final recorded = await pumpPage(
      tester,
      entry: itemWith(links: [catalogLink(href: '/1.epub')]),
      ownedItems: owned,
    );

    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Add to collection'), findsNothing);

    await tester.tap(find.text('Open'));
    expect(recorded.opened, ['held']);
    expect(recorded.acquired, isEmpty);
  });

  testWidgets('an acquisition in flight replaces the button with progress', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(links: [catalogLink(href: '/1.epub')]),
      status: acquiring(0.3),
    );

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Add to collection'), findsNothing);
  });

  testWidgets('a source that published nothing to take says so', (
    tester,
  ) async {
    await pumpPage(tester, entry: itemWith());

    expect(find.text('No download formats available'), findsOneWidget);
    expect(find.text('Add to collection'), findsNothing);
  });

  testWidgets('a source that published only a format the app cannot take '
      'names both', (tester) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.pdf', type: 'PDF', title: 'PDF')],
      ),
      preferredLink: (_) => null,
    );

    expect(
      find.text(
        'A source published this only as PDF, which this app cannot open.',
      ),
      findsOneWidget,
    );
    expect(find.text('Add to collection'), findsNothing);
    expect(find.text('No download formats available'), findsNothing);
  });

  testWidgets('the unopenable sentence keeps the source\'s own name for '
      'the file', (tester) async {
    // Main's own rule, and main's own ARB says so: "{format} is the catalog's
    // own name for the file" (3eb75a2e:lib/l10n/app_en.arb,
    // @opdsUnsupportedFormatOnly). The app's word for a format it cannot open
    // is "Unknown", which is the one word this sentence cannot say.
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.txt', title: 'Plain Text UTF-8')],
      ),
      preferredLink: (_) => null,
    );

    expect(
      find.text(
        'A source published this only as Plain Text UTF-8, which this app '
        'cannot open.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a source that wrote a sentence instead of a label gets the '
      'app\'s word', (tester) async {
    // Green before and after the fix, and here for that reason: it is the
    // case that catches the wrong one-liner. A fix that always took
    // link.title would pass the case above and break this one.
    await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(
            href: '/1.txt',
            title: 'Download the plain text file for any reader.',
          ),
        ],
      ),
      preferredLink: (_) => null,
    );

    expect(
      find.text(
        'A source published this only as File, which this app cannot open.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the other files are one section away', (tester) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.pdf', title: 'PDF'),
        ],
      ),
    );

    expect(find.text('Other formats (1)'), findsOneWidget);
    expect(find.text('PDF'), findsNothing);

    await tester.tap(find.text('Other formats (1)'));
    await tester.pumpAndSettle();
    expect(find.text('PDF'), findsOneWidget);
  });

  testWidgets('an other-format row acquires its own link', (tester) async {
    final recorded = await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.pdf', title: 'PDF'),
        ],
      ),
    );

    await tester.tap(find.text('Other formats (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PDF'));
    expect(recorded.acquired, ['/1.pdf']);
  });

  testWidgets('a file this app cannot take is not offered at all', (
    tester,
  ) async {
    // Main built the page's split from `downloadableLinks` — the links it
    // could open, in its own order (`opds_book_page.dart:76-79` at fablum's
    // 3eb75a2e). Listing the rest offers a tap that starts an import that
    // cannot finish.
    await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.mobi', title: 'MOBI'),
        ],
      ),
      acquirableLinks: (links) => [
        for (final link in links)
          if (link.href.endsWith('.epub')) link,
      ],
    );

    expect(find.text('Other formats (1)'), findsNothing);
    expect(find.text('MOBI'), findsNothing);
  });

  testWidgets('the source\'s description is drawn in its own words', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.epub')],
        descriptionMarkup: '<p>Something to read.</p>',
      ),
    );

    expect(find.textContaining('Something to read.'), findsOneWidget);
  });

  testWidgets('what the source filed around its summary is one tap away', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [catalogLink(href: '/1.epub')],
        details: '<p>Filed around it.</p>',
      ),
    );

    expect(find.text('More information'), findsOneWidget);
    expect(find.textContaining('Filed around it.'), findsNothing);
  });

  testWidgets('the page draws its blocks in one fixed order', (tester) async {
    await pumpPage(
      tester,
      entry: itemWith(
        links: [
          catalogLink(href: '/1.epub', title: 'EPUB'),
          catalogLink(href: '/1.pdf', title: 'PDF'),
        ],
        details: '<p>Filed around it.</p>',
      ),
      feed: catalogFeed(
        entries: [
          catalogEntry(
            id: '1',
            links: [
              catalogLink(
                href: '/austen',
                rel: CatalogLinkRel.related,
                title: 'By Austen, Jane…',
              ),
            ],
          ),
        ],
        links: [
          catalogLink(
            href: 'https://source.test/item/1',
            rel: CatalogLinkRel.alternate,
            type: 'text/html',
          ),
        ],
      ),
    );

    double topOf(String label) => tester.getTopLeft(find.text(label)).dy;

    expect(topOf('More information'), lessThan(topOf('Other formats (1)')));
    expect(
      topOf('Other formats (1)'),
      lessThan(topOf('More from this catalog (1)')),
    );
    expect(
      topOf('More from this catalog (1)'),
      lessThan(topOf('Visit A source')),
    );
  });

  testWidgets('a way out walks the catalog rather than opening a page', (
    tester,
  ) async {
    final recorded = await pumpPage(
      tester,
      entry: itemWith(links: [catalogLink(href: '/1.epub')]),
      feed: catalogFeed(
        entries: [
          catalogEntry(
            id: '1',
            links: [
              catalogLink(
                href: '/austen',
                rel: CatalogLinkRel.related,
                title: 'By Austen, Jane…',
              ),
            ],
          ),
        ],
      ),
    );

    await tester.tap(find.text('More from this catalog (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By Austen, Jane…'));
    expect(recorded.walked, ['/austen']);
  });

  testWidgets('the credit row is last, and only where the source has one', (
    tester,
  ) async {
    await pumpPage(
      tester,
      entry: itemWith(links: [catalogLink(href: '/1.epub')]),
      feed: catalogFeed(
        links: [
          catalogLink(
            href: 'https://source.test/item/1',
            rel: CatalogLinkRel.alternate,
            type: 'text/html',
          ),
        ],
      ),
    );

    expect(find.text('Visit A source'), findsOneWidget);
  });

  testWidgets('a sparse response renders without gaps', (tester) async {
    await pumpPage(tester, entry: itemWith(author: null));

    expect(find.text('An item'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
