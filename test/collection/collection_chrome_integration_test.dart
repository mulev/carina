// The whole chrome over one grid: the app declares its dimensions, carina
// renders the affordances, and every query stays on the app's side of the
// line. Nothing here reaches into carina, and nothing in carina learns that an
// item has a flavour.
import 'dart:async';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/filter_flavours.dart';
import '../helpers/test_item.dart';

/// A screen with the full chrome, standing in for what Phase 33 writes.
class _Shelf extends StatefulWidget {
  const _Shelf({required this.online});

  final Stream<bool> online;

  @override
  State<_Shelf> createState() => _ShelfState();
}

class _ShelfState extends State<_Shelf> {
  static final _catalogue = <(TestItem, Flavour)>[
    (
      testItem(id: 'a', title: 'Alpha', addedAt: DateTime.utc(2026)),
      Flavour.fiction,
    ),
    (
      testItem(id: 'b', title: 'Beta', addedAt: DateTime.utc(2026, 1, 2)),
      Flavour.science,
    ),
    (
      testItem(id: 'c', title: 'Gamma', addedAt: DateTime.utc(2026, 1, 3)),
      Flavour.fiction,
    ),
    (
      testItem(id: 'd', title: 'Delta', addedAt: DateTime.utc(2026, 1, 4)),
      Flavour.science,
    ),
  ];

  late final CollectionSearchController _search;
  late final CollectionSortController _sort;
  Flavour? _flavour;

  @override
  void initState() {
    super.initState();
    _search = CollectionSearchController()..addListener(_reload);
    _sort = CollectionSortController(
      fields: [
        CollectionSortField(
          id: 'title',
          label: (_) => 'Title',
          defaultDirection: SortDirection.ascending,
        ),
        CollectionSortField(id: 'dateAdded', label: (_) => 'Date Added'),
      ],
    )..addListener(_reload);
  }

  @override
  void dispose() {
    _search.dispose();
    _sort.dispose();
    super.dispose();
  }

  void _reload() {
    if (mounted) setState(() {});
  }

  /// The app's own query: filter, search, sort. Carina ships none of it.
  List<TestItem> get _visible {
    final rows = _catalogue
        .where((row) => _flavour == null || row.$2 == _flavour)
        .map((row) => row.$1)
        .where(
          (item) =>
              !_search.hasValidQuery ||
              item.title.toLowerCase().contains(_search.query.toLowerCase()),
        )
        .toList();
    final spec = _sort.spec;
    rows.sort((a, b) {
      final ascending = spec.field.id == 'title'
          ? a.title.compareTo(b.title)
          : a.addedAt.compareTo(b.addedAt);
      return spec.direction == SortDirection.ascending ? ascending : -ascending;
    });
    return rows;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: CollectionAppBar(
      search: _search,
      sort: _sort,
      onSortSelected: _sort.select,
    ),
    body: Column(
      children: [
        CollectionFilterChips<Flavour>(
          dimension: CollectionFilterDimension<Flavour>(
            id: 'flavour',
            values: const [Flavour.fiction, Flavour.science],
            valueLabel: flavourLabel,
            selected: _flavour,
            onSelected: (value) => setState(() => _flavour = value),
          ),
        ),
        Expanded(
          child: CollectionGrid<TestItem>(
            items: _visible,
            actions: (item) => const [],
            onOpen: (_) {},
          ),
        ),
      ],
    ),
    floatingActionButton: CollectionFab(
      actions: [
        CollectionAddAction(
          icon: Icons.folder_open,
          label: 'From Files',
          onInvoke: () {},
        ),
        CollectionAddAction(
          icon: Icons.link,
          label: 'Download from URL',
          onInvoke: () {},
          requiresNetwork: true,
        ),
      ],
      onlineStream: widget.online,
      initialIsOnline: true,
    ),
  );
}

void main() {
  // Past the search controller's default debounce.
  const pastDebounce = Duration(milliseconds: 150);

  // The sort controller persists every selection, as it does in an app.
  setUp(() => SharedPreferences.setMockInitialValues({}));

  List<String> titles(WidgetTester tester) => tester
      .widgetList<CarinaItemTile>(find.byType(CarinaItemTile))
      .map((tile) => tile.title)
      .toList();

  Future<void> pumpShelf(WidgetTester tester, {Stream<bool>? online}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: _Shelf(online: online ?? Stream<bool>.value(true)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a search narrows the grid to what matches', (tester) async {
    await pumpShelf(tester);
    expect(titles(tester), ['Alpha', 'Beta', 'Delta', 'Gamma']);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Alp');
    await tester.pump(pastDebounce);
    await tester.pumpAndSettle();

    expect(titles(tester), ['Alpha']);
  });

  testWidgets('choosing the field in force reverses the grid', (tester) async {
    await pumpShelf(tester);
    expect(titles(tester), ['Alpha', 'Beta', 'Delta', 'Gamma']);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title'));
    await tester.pumpAndSettle();

    expect(titles(tester), ['Gamma', 'Delta', 'Beta', 'Alpha']);
  });

  testWidgets('a filter chip narrows the grid and the all chip widens it', (
    tester,
  ) async {
    await pumpShelf(tester);

    await tester.tap(find.text('Fiction'));
    await tester.pumpAndSettle();
    expect(titles(tester), ['Alpha', 'Gamma']);

    await tester.tap(find.byKey(CollectionFilterChips.allChipKey));
    await tester.pumpAndSettle();
    expect(titles(tester), ['Alpha', 'Beta', 'Delta', 'Gamma']);
  });

  testWidgets('going offline disables only the network-gated row', (
    tester,
  ) async {
    final online = StreamController<bool>.broadcast();
    addTearDown(online.close);
    await pumpShelf(tester, online: online.stream);

    await tester.tap(find.byIcon(Icons.add), warnIfMissed: false);
    await tester.pumpAndSettle();
    online.add(false);
    await tester.pumpAndSettle();

    final fab = tester.widget<CarinaFab>(find.byType(CarinaFab));

    expect(fab.actions!.take(2).map((action) => action.onPressed != null), [
      true,
      false,
    ]);
    expect(find.text('Offline mode'), findsOneWidget);
  });
}
