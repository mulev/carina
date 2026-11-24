// New: the donor's `OpdsCatalogEntries` had no suite of its own — the shape
// it chooses was asserted through the body. Carina's choice is one widget, so
// it is asserted at the two window widths that produce the two shapes.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogLink(href: '/$id.epub')],
  );

  CatalogEntry linkOut(String id) => catalogEntry(
    id: id,
    title: 'Elsewhere $id',
    links: [catalogNavigationLink(href: 'https://elsewhere.test/$id')],
  );

  Future<void> pumpList(
    WidgetTester tester, {
    required Size size,
    int rows = 3,
    int linksOut = 0,
    VoidCallback? onLoadMore,
    bool hasNextPage = false,
    bool isLoadingNextPage = false,
    Future<void> Function()? onRefresh,
    TargetPlatform? platform,
  }) => pumpChrome(
    tester,
    CatalogEntryList(
      rows: [for (var i = 0; i < rows; i++) row('$i')],
      linksOut: [for (var i = 0; i < linksOut; i++) linkOut('out$i')],
      padding: EdgeInsets.zero,
      onRefresh: onRefresh ?? () async {},
      onEntryTap: (_) {},
      onLoadMore: onLoadMore,
      hasNextPage: hasNextPage,
      isLoadingNextPage: isLoadingNextPage,
      buildRow: (entry, {required isLinkOut}) =>
          Text('${isLinkOut ? 'out: ' : ''}${entry.title}'),
    ),
    size: size,
    platform: platform,
  );

  testWidgets('the single-column band draws the rows as a list', (
    tester,
  ) async {
    await pumpList(tester, size: phoneWindow);

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(CatalogEntryGrid), findsNothing);
    expect(find.text('Item 0'), findsOneWidget);
  });

  testWidgets('a window with a rail draws the rows as a grid', (tester) async {
    await pumpList(tester, size: railWindow);

    expect(find.byType(CatalogEntryGrid), findsOneWidget);
  });

  testWidgets('the rows that leave the source follow the list', (tester) async {
    await pumpList(tester, size: phoneWindow, linksOut: 2);

    expect(find.text('out: Elsewhere out0'), findsOneWidget);
    expect(find.text('out: Elsewhere out1'), findsOneWidget);
  });

  testWidgets('the grid puts those rows under its tiles', (tester) async {
    await pumpList(tester, size: railWindow, linksOut: 1);

    expect(find.text('out: Elsewhere out0'), findsOneWidget);
  });

  testWidgets('a page in flight draws one spinner at the foot', (tester) async {
    await pumpList(tester, size: phoneWindow, isLoadingNextPage: true);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the last row asks for the next page the level advertises', (
    tester,
  ) async {
    var asked = 0;
    await pumpList(
      tester,
      size: phoneWindow,
      hasNextPage: true,
      onLoadMore: () => asked++,
    );
    await tester.pump();

    expect(asked, greaterThan(0));
  });

  testWidgets('a level with no next page never asks', (tester) async {
    var asked = 0;
    await pumpList(tester, size: phoneWindow, onLoadMore: () => asked++);
    await tester.pump();

    expect(asked, 0);
  });

  testWidgets('both shapes are under one pull-to-refresh', (tester) async {
    await pumpList(tester, size: phoneWindow);
    expect(find.byType(RefreshIndicator), findsOneWidget);

    await pumpList(tester, size: railWindow);
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });

  // CAT-20 asks one runtime question no file answers: does a drag that begins
  // with the tablet grid at rest at the top arm the indicator? The SDK arms it
  // only on a ScrollStartNotification whose metrics read extentBefore == 0.0
  // (refresh_indicator.dart:405-419), so the two cases below differ in exactly
  // one thing — where the grid stood when the finger went down.
  ScrollPosition gridPosition(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(CatalogEntryGrid),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  /// The walk's middle profile: 780 pt of travel over 26 steps, a frame apart,
  /// released by the caller.
  ///
  /// It starts 40 pt below the grid's top edge, so the travel stays inside the
  /// window. Under the iOS physics the walked device runs, every step past the
  /// boundary is damped by `0.52 * (1 - overscroll / viewport)^2`
  /// (scroll_physics.dart:700-707), so 780 pt of travel accumulates roughly
  /// 270 pt of overscroll — against the 133 pt that arms the indicator on an
  /// 800 pt viewport (refresh_indicator.dart:516-529, container extent
  /// 0.25 * 800 = 200, armed at 2/3 of it).
  Future<TestGesture> dragGridDown(WidgetTester tester) async {
    final grid = tester.getRect(find.byType(CatalogEntryGrid));
    final gesture = await tester.startGesture(
      Offset(grid.center.dx, grid.top + 40),
    );
    for (var step = 0; step < 26; step++) {
      await gesture.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return gesture;
  }

  testWidgets('a drag from the top of the tablet grid refreshes', (
    tester,
  ) async {
    var refreshes = 0;
    await pumpList(
      tester,
      size: railWindow,
      rows: 60,
      platform: TargetPlatform.iOS,
      onRefresh: () async {
        refreshes++;
      },
    );

    // The case is only about a drag from the top, so it states the position
    // rather than assuming it — and a grid too short to scroll would make the
    // sibling case below meaningless.
    expect(gridPosition(tester).extentBefore, 0.0);
    expect(gridPosition(tester).maxScrollExtent, greaterThan(400));

    final gesture = await dragGridDown(tester);
    expect(gridPosition(tester).pixels, lessThan(0));
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  });

  testWidgets('the same drag begun below the top refreshes nothing', (
    tester,
  ) async {
    var refreshes = 0;
    await pumpList(
      tester,
      size: railWindow,
      rows: 60,
      platform: TargetPlatform.iOS,
      onRefresh: () async {
        refreshes++;
      },
    );

    await tester.drag(find.byType(CatalogEntryGrid), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(gridPosition(tester).extentBefore, greaterThan(0));

    final gesture = await dragGridDown(tester);
    // The travel is long enough to carry the grid back to the top and past it
    // — the gesture is live and the boundary is reached — and still nothing
    // arms, because arming was decided at the drag's first notification.
    expect(gridPosition(tester).pixels, lessThan(0));
    expect(find.byType(RefreshProgressIndicator), findsNothing);

    await gesture.up();
    await tester.pumpAndSettle();

    expect(refreshes, 0);
  });
}
