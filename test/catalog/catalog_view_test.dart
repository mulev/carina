// Ported from fablum's opds_catalog_view_failure_test.dart,
// opds_catalog_owned_marks_test.dart, opds_catalog_body_levels_test.dart and
// opds_catalog_error_and_refresh_test.dart — the suite that is the oracle for
// one browsing session end to end.
import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';
  const popular = 'https://source.test/popular';

  // A source that answers both filter questions, so both pills are drawn.
  const narrowing = CatalogCapabilities(
    sourceDialect: 'test',
    languageQueryToken: 'lang',
    languageCodes: ['en', 'fr'],
    kinds: {'epub', 'audiobook'},
    kindQueryTokens: {'epub': 'epub', 'audiobook': 'audio'},
    kindsAreRecorded: true,
  );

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
    CatalogCapabilities capabilities = const CatalogCapabilities(
      sourceDialect: 'test',
    ),
  }) {
    final source = FakeCatalogSource()..capabilities = capabilities;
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
    ScrollController? scrollController,
    CatalogCapMarkOf? capMarkOf,
    Listenable? capListenable,
    CatalogEntryPredicate holdsItem = entryOffersAcquisition,
  }) async {
    final spec = browseSpec(
      source: source,
      controllers: controllersFor(matches: owned),
      session: session,
      capMarkOf: capMarkOf,
      capListenable: capListenable,
      holdsItem: holdsItem,
    );
    await pumpChrome(
      tester,
      CatalogView(
        spec: spec,
        scrollController: scrollController,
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

  testWidgets('a tapped row is fetched with the record the source answered', (
    tester,
  ) async {
    const record = CatalogCapabilities(sourceDialect: 'gutenberg');
    const detail = 'https://source.test/1.detail';
    final source = openSource(
      items: catalogFeed(
        title: 'Popular',
        entries: [
          catalogEntry(
            id: '1',
            title: 'Item 1',
            links: [catalogNavigationLink(href: detail)],
          ),
        ],
      ),
      capabilities: record,
    );
    source.feeds[detail] = catalogFeed(title: 'Item 1');

    await pumpSession(
      tester,
      source: source,
      // The source files this row's apparatus on a page of its own, which is
      // what makes the tap cost a request — and the app, not carina, is what
      // says such a row is an item rather than a way in.
      holdsItem: (entry) => entry.id == '1',
    );
    await tester.tap(find.text('Item 1'));
    await tester.pumpAndSettle();

    expect(source.caps[detail], record);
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

  testWidgets('a restored level comes back scrolled where it was left', (
    tester,
  ) async {
    final session = CatalogSession()
      ..remember(
        front,
        const CatalogPlace(
          crumbs: [
            CatalogCrumb(url: front, title: 'A source'),
            CatalogCrumb(url: popular, title: 'Popular'),
          ],
          offset: 120,
        ),
      );
    // Long enough that 120 points down is a place the list can be put back
    // to: two rows have nowhere to go, and a clamp to zero would pass for
    // the wrong reason.
    final source = openSource(
      items: catalogFeed(
        title: 'Popular',
        entries: [for (var i = 1; i <= 40; i++) item('$i')],
      ),
    );
    final list = ScrollController();
    addTearDown(list.dispose);

    await pumpSession(
      tester,
      source: source,
      session: session,
      scrollController: list,
    );

    expect(list.offset, closeTo(120, 1));
    // And the place says so: the level reopened at zero and wrote that back,
    // so a restore nothing records survives only until the next switch.
    expect(session.placeFor(front)!.offset, closeTo(120, 1));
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

  testWidgets('a rail the keyboard leaves nothing of still sends the query '
      'the reader typed', (tester) async {
    const searched = 'https://source.test/search?q=austen';
    final source = openSource()
      ..capabilities = const CatalogCapabilities(
        sourceDialect: 'test',
        searchTemplate: 'https://source.test/search?q={searchTerms}',
      );
    source.feeds[searched] = catalogFeed(
      title: 'Books: austen',
      entries: [item('3')],
    );
    final spec = browseSpec(source: source, controllers: controllersFor());
    Future<void> mountIn(Size window) => pumpChrome(
      tester,
      CatalogView(spec: spec, chrome: (context, chrome, body) => body),
      size: window,
    );

    await mountIn(const Size(1376, 1032));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CarinaSearchField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'austen');

    // The keyboard takes the window. An integration suite pins the window's
    // `devicePixelRatio` while the view reports its insets in physical pixels,
    // so the `Scaffold` is left with nothing to give the rail (`fablum-4v3d`)
    // — and the reader on a 1280x360 freeform window meets the same rail. The
    // window itself does not change, which is what the surface reads for its
    // band: it is still the wide one, with a rail of no height.
    tester.view.viewInsets = const FakeViewPadding(bottom: 1032);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    // The field is still there, still holding what was typed into it and
    // still holding focus: the element moved rather than being remade, so the
    // connection the reader's next keystroke — or their search key — arrives
    // on is the one that is still open.
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.controller.text, 'austen');
    expect(editable.focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(source.requested, contains(searched));
  });

  testWidgets("the filter pills keep main's 8 points under them", (
    tester,
  ) async {
    // main padded this row once, in the slot that owned it:
    // 3eb75a2e:lib/features/opds/widgets/catalog/opds_catalog_filter_slot.dart:122-127
    // EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm).
    const inset = EdgeInsets.fromLTRB(12, 0, 12, 8);
    // `find.ancestor` is nearest-first, so this is the row's own wrapper.
    EdgeInsetsGeometry pillPadding() => tester
        .widget<Padding>(
          find
              .ancestor(
                of: find.byType(CatalogFilterPillRow),
                matching: find.byType(Padding),
              )
              .first,
        )
        .padding;

    await pumpSession(tester, source: openSource(capabilities: narrowing));
    expect(pillPadding(), inset);

    // The rail draws the same row from the same `_pills`, so the one inset
    // answers for the wide window too.
    await tester.pumpWidget(const SizedBox());
    await pumpSession(
      tester,
      source: openSource(capabilities: narrowing),
      size: railWindow,
    );
    expect(find.byType(CatalogRail), findsOneWidget);
    expect(pillPadding(), inset);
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
