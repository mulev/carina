// The source-level half of fablum's
// test/features/opds/acceptance/catalog_request_budget_test.dart. Its
// widget-level half drives the catalog chrome and ports with Phase 31's
// reference app, not here.
//
// This suite restates no number of its own. It records the addresses a whole
// walk asked for, in order, and compares the list — so an extra request is
// reported by name instead of as an off-by-one. The source is held in a
// variable typed `CatalogSource`: the walk runs entirely through the contract,
// which is what proves the dialect is substitutable.
import 'package:carina/catalog.dart';
import 'package:carina/utils.dart';
import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

import 'opds_fixture_catalog.dart';

/// Every address the scripted walk may ask for, in order. Each one is a key in
/// test/fixtures/opds/manifest.json, so this list cannot drift onto the
/// network: anything else fails in the fixture catalog's own tear-down.
const kGutenbergWalk = <String>[
  'https://www.gutenberg.org/ebooks.opds/',
  'https://www.gutenberg.org/ebooks/search.opds/?sort_order=downloads',
  'https://www.gutenberg.org/ebooks/search.opds/?sort_order=release_date',
  'https://www.gutenberg.org/ebooks/search.opds/?sort_order=downloads&start_index=26',
  'https://www.gutenberg.org/ebooks/1342.opds',
];

/// The search description this catalog's root points at. A probe of a source
/// nothing is stored about fetches it once; it is not a second reading of the
/// root, which is what the budget above is about.
const kSearchDescription = 'https://www.gutenberg.org/catalog/osd-books.xml';

/// The way out of [feed] the catalog titled [title].
String wayIn(CatalogFeed feed, String title) =>
    feed.entries.firstWhere((e) => e.title == title).navigationLink!.href;

void main() {
  setUpAll(CarinaLogger.enableTestMode);

  test(
    'the addresses a walk asks for equal kGutenbergWalk, in order',
    () async {
      final catalog = OpdsFixtureCatalog.install();
      // Typed as the contract, never as the dialect: the walk below is every
      // request the chrome would make, and none of it names OPDS.
      final CatalogSource source = catalog.source;

      final root = await source.fetch(Uri.parse(kGutenbergWalk[0]));
      final popular = await source.fetch(Uri.parse(wayIn(root, 'Popular')));
      await source.fetch(Uri.parse(wayIn(root, 'Latest')));
      await source.fetch(Uri.parse(popular.nextLink!.href));
      await source.fetch(Uri.parse(wayIn(popular, 'Pride and Prejudice')));

      expect(catalog.requestedUrls, kGutenbergWalk);
    },
  );

  test('walking back over ground already covered costs nothing', () async {
    final catalog = OpdsFixtureCatalog.install();
    final CatalogSource source = catalog.source;

    final root = await source.fetch(Uri.parse(kGutenbergWalk[0]));
    await source.fetch(Uri.parse(wayIn(root, 'Popular')));
    // Back to the front page, then into Popular a second time: both are in
    // the five-minute cache, so neither leaves the process.
    await source.fetch(Uri.parse(kGutenbergWalk[0]));
    await source.fetch(Uri.parse(wayIn(root, 'Popular')));

    expect(catalog.requestedUrls, [kGutenbergWalk[0], kGutenbergWalk[1]]);
  });

  test('a cold open asks for the root once, probe first', () async {
    final catalog = OpdsFixtureCatalog.install();
    final CatalogSource source = catalog.source;

    // The order the chrome uses: the record for a source nothing is stored
    // about, then the root it was read for.
    final record = await source.probe(Uri.parse(kGutenbergWalk[0]));
    await source.fetch(Uri.parse(kGutenbergWalk[0]), caps: record);

    expect(catalog.requestedUrls, [kGutenbergWalk[0], kSearchDescription]);
  });

  test('a cold open asks for the root once, root first', () async {
    final catalog = OpdsFixtureCatalog.install();
    final CatalogSource source = catalog.source;

    // The other order, which a host that fetches before it probes uses. The
    // probe reads the parse the fetch already paid for.
    await source.fetch(Uri.parse(kGutenbergWalk[0]));
    await source.probe(Uri.parse(kGutenbergWalk[0]));

    expect(catalog.requestedUrls, [kGutenbergWalk[0], kSearchDescription]);
  });

  test('no address is asked for twice in one walk', () async {
    final catalog = OpdsFixtureCatalog.install();
    final CatalogSource source = catalog.source;

    final root = await source.fetch(Uri.parse(kGutenbergWalk[0]));
    for (final title in ['Popular', 'Latest', 'Random']) {
      await source.fetch(Uri.parse(wayIn(root, title)));
    }

    expect(
      catalog.requestedUrls.toSet(),
      hasLength(catalog.requestedUrls.length),
    );
  });

  test('a record naming the wrong dialect is re-derived, not obeyed', () async {
    // The archive is served to a source whose `standard` entry cannot read
    // anything, so only the Gutenberg reading can answer. The record says
    // `standard`; the feed still comes back, read the way it had to be.
    final catalog = OpdsFixtureCatalog.install(
      dialects: const {
        'standard': UnreadableDialect(),
        'gutenberg': GutenbergEntryDialect(),
      },
    );
    final CatalogSource source = catalog.source;

    final feed = await source.fetch(
      Uri.parse(kGutenbergWalk[0]),
      caps: const CatalogCapabilities(sourceDialect: 'standard'),
    );
    final record = await source.probe(Uri.parse(kGutenbergWalk[0]));

    expect(feed.title, 'Project Gutenberg');
    expect(record.sourceDialect, 'gutenberg');
  });
}
