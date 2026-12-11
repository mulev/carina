// What the seven acceptance suites browse: one fake source with a front page,
// two ways in, a level of items and a search service. Not a test.
//
// The donor's harness replayed a recorded response archive; that archive is an
// OPDS artefact and stays with the dialect, so carina's acceptance suites
// build the responses they are about.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../catalog_chrome_harness.dart';
import '../catalog_feed_builders.dart';

/// The source's own front page.
const String frontUrl = 'https://source.test/front';

/// The way in the items come from.
const String popularUrl = 'https://source.test/popular';

/// A second way in, holding nothing.
const String recentUrl = 'https://source.test/recent';

/// Where a search is sent.
const String searchUrl = 'https://source.test/search?q={searchTerms}';

/// One row the source published files for.
CatalogEntry acceptanceItem(
  String id, {
  String? language,
  String? type = 'application/epub+zip',
  String? subject,
}) => catalogEntry(
  id: id,
  title: 'Item $id',
  author: 'An author',
  language: language,
  subjects: [if (subject != null) catalogSubject(subject)],
  links: [catalogLink(href: 'https://source.test/$id.epub', type: type)],
);

/// One way in.
CatalogEntry acceptanceWayIn(String title, String href) => catalogEntry(
  id: title,
  title: title,
  summary: 'Index of the 42 items',
  links: [catalogNavigationLink(href: href)],
);

/// A source answering a front page, two ways in and one level of items.
FakeCatalogSource acceptanceSource({
  List<CatalogEntry>? items,
  CatalogCapabilities? capabilities,
  bool withSearch = false,
}) => FakeCatalogSource()
  ..capabilities =
      capabilities ??
      CatalogCapabilities(
        sourceDialect: 'test',
        primaryWayIn: popularUrl,
        searchTemplate: withSearch ? searchUrl : null,
        searchExamples: withSearch ? const ['whales'] : const [],
      )
  ..feeds[frontUrl] = catalogFeed(
    title: 'A source',
    entries: [
      acceptanceWayIn('Popular', popularUrl),
      acceptanceWayIn('Recent', recentUrl),
    ],
  )
  ..feeds[popularUrl] = catalogFeed(
    title: 'Popular',
    entries: items ?? [acceptanceItem('1'), acceptanceItem('2')],
  )
  ..feeds[recentUrl] = catalogFeed(title: 'Recent');

/// Mounts one browsing session over [source] and settles its first open.
///
/// Returns the spec, so a case can read the controllers the session ran on.
Future<CatalogBrowseSpec> openCatalog(
  WidgetTester tester, {
  required FakeCatalogSource source,
  Map<String, OwnedItemMatch> owned = const {},
  Size size = phoneWindow,
  CatalogSession? session,
  Future<bool> Function(BuildContext context)? canAcquire,
  Future<void> Function(CatalogEntry entry, CatalogLink link)? onAcquire,
  CatalogRowAcquisition? acquisition,
  bool settle = true,
}) async {
  final spec = browseSpec(
    source: source,
    controllers: controllersFor(matches: owned),
    session: session,
    canAcquire: canAcquire,
    onAcquire: onAcquire,
    acquisition: acquisition,
  );
  await pumpChrome(tester, CatalogPage(spec: spec), size: size);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // A skeleton draws an indeterminate spinner, which schedules frames for
    // as long as it is on screen: settling here would never return.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
  return spec;
}
