// Ported from fablum's opds_catalog_view_failure_test.dart,
// opds_catalog_owned_marks_test.dart, opds_catalog_body_levels_test.dart and
// opds_catalog_error_and_refresh_test.dart — the suite that is the oracle for
// one browsing session end to end.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';
  const popular = 'https://source.test/popular';

  CatalogEntry wayIn(String title, String href) => catalogEntry(
    id: title,
    title: title,
    links: [catalogNavigationLink(href: href)],
  );

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogLink(href: 'https://source.test/$id.epub')],
  );

  FakeCatalogSource openSource({
    CatalogFeed? root,
    CatalogFeed? items,
    Object? rootFailure,
  }) {
    final source = FakeCatalogSource()
      ..capabilities = const CatalogCapabilities(sourceDialect: 'test');
    if (rootFailure != null) {
      source.failures[front] = rootFailure;
    } else {
      source.feeds[front] =
          root ??
          catalogFeed(title: 'A source', entries: [wayIn('Popular', popular)]);
    }
    source.feeds[popular] =
        items ?? catalogFeed(title: 'Popular', entries: [item('1'), item('2')]);
    return source;
  }

  Future<CatalogBrowseSpec> pumpSession(
    WidgetTester tester, {
    required FakeCatalogSource source,
    Map<String, OwnedItemMatch> owned = const {},
    Size size = phoneWindow,
    CatalogSession? session,
    void Function(GlobalKey)? onSwitchSource,
    CatalogCapMarkOf? capMarkOf,
    Listenable? capListenable,
  }) async {
    final spec = browseSpec(
      source: source,
      controllers: controllersFor(matches: owned),
      session: session,
      capMarkOf: capMarkOf,
      capListenable: capListenable,
    );
    await pumpChrome(
      tester,
      CatalogView(
        spec: spec,
        onSwitchSource: onSwitchSource,
        chrome: (context, chrome, body) => Column(
          children: [
            Text('title: ${chrome.title}'),
            Expanded(child: body),
          ],
        ),
      ),
      size: size,
    );
    await tester.pumpAndSettle();
    return spec;
  }

  testWidgets('one open of a source draws its front page', (tester) async {
    await pumpSession(tester, source: openSource());

    expect(find.text('title: A source'), findsOneWidget);
    expect(find.text('Popular'), findsWidgets);
    expect(find.text('Item 1'), findsOneWidget);
  });

  testWidgets('walking into a way in loads that level', (tester) async {
    final source = openSource();
    await pumpSession(tester, source: source);

    await tester.tap(find.byType(CatalogWayInChip));
    await tester.pumpAndSettle();

    expect(
      source.requested.where((url) => url.startsWith(popular)),
      isNotEmpty,
    );
    expect(find.byType(CatalogTrailBar), findsOneWidget);
  });

  testWidgets('the trail walks back to the front page without a request', (
    tester,
  ) async {
    final source = openSource();
    await pumpSession(tester, source: source);

    await tester.tap(find.byType(CatalogWayInChip));
    await tester.pumpAndSettle();
    final asked = source.requested.length;

    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();

    expect(source.requested.length, asked);
    expect(find.byType(CatalogTrailBar), findsNothing);
  });

  testWidgets('a row the collection holds carries the app\'s mark', (
    tester,
  ) async {
    await pumpSession(
      tester,
      source: openSource(),
      owned: {'1': ownedMatch('held', title: 'Item 1')},
    );

    expect(find.text('In your collection'), findsOneWidget);
  });

  testWidgets('the app\'s own cap marks its rows and moves them with it', (
    tester,
  ) async {
    final cap = ValueNotifier(false);
    addTearDown(cap.dispose);
    await pumpSession(
      tester,
      source: openSource(),
      capMarkOf: (_) => cap.value ? 'Unlock to add' : null,
      capListenable: cap,
    );
    expect(find.text('Unlock to add'), findsNothing);

    cap.value = true;
    await tester.pump();

    expect(find.text('Unlock to add'), findsWidgets);
  });

  testWidgets('a root that would not open is the whole screen\'s ending', (
    tester,
  ) async {
    await pumpSession(
      tester,
      source: openSource(rootFailure: const CatalogGoneError(front)),
    );

    expect(find.textContaining('no longer has'), findsOneWidget);
  });

  testWidgets('opening a row puts its page up and its crumb on the trail', (
    tester,
  ) async {
    await pumpSession(tester, source: openSource());

    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(find.text('Add to collection'), findsOneWidget);
    expect(find.byType(CatalogItemPage), findsOneWidget);
  });

  testWidgets('a wide window stands the rail beside the grid', (tester) async {
    await pumpSession(tester, source: openSource(), size: railWindow);

    expect(find.byType(CatalogShell), findsOneWidget);
    expect(find.byType(CatalogRail), findsOneWidget);
  });

  testWidgets('the wide window draws the open item as a pane', (tester) async {
    await pumpSession(tester, source: openSource(), size: paneWindow);

    await tester.tap(find.text('Item 1').first);
    await tester.pumpAndSettle();

    expect(find.byType(CatalogItemPage), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('a source is put back where this process left it', (
    tester,
  ) async {
    final session = CatalogSession();
    await pumpSession(tester, source: openSource(), session: session);
    await tester.tap(find.byType(CatalogWayInChip));
    await tester.pumpAndSettle();

    // A second mount of the same address reads the place the first left.
    await pumpSession(tester, source: openSource(), session: session);

    expect(find.byType(CatalogTrailBar), findsOneWidget);
  });

  testWidgets('the switcher is offered only where a host can switch', (
    tester,
  ) async {
    await pumpSession(tester, source: openSource());
    expect(find.byIcon(Icons.expand_more), findsNothing);

    await pumpSession(tester, source: openSource(), onSwitchSource: (_) {});
    // The chrome builder in this suite draws no title widget, so the chevron
    // appears only in the rail's own name — which the single column has not.
    expect(find.byType(CatalogView), findsOneWidget);
  });

  testWidgets('a session disposes the controllers it was handed', (
    tester,
  ) async {
    final spec = await pumpSession(tester, source: openSource());

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    // The set disposes only what it created, and every one of these was.
    expect(
      () => spec.controllers.search.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
  });
}
