import 'dart:async';

import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';

import '{{{item_noun}}}.dart';
{{#store}}import '{{{item_noun}}}_store.dart';
{{/store}}{{#catalog}}import 'catalog_screen.dart';
{{/catalog}}{{#guidance}}import 'guidance_lessons.dart';
{{/guidance}}import 'l10n/app_localizations.dart';
{{#viewer}}import 'viewer_screen.dart';
{{/viewer}}
/// The app's first screen: every {{{item_noun}}} it holds, as a grid.
///
/// Carina owns the grid, the cards, the long-press menu and the empty state.
/// What a {{{item_noun}}} is, where the list comes from and what opening one
/// means are this app's.
class {{{item_label}}}CollectionScreen extends StatefulWidget {
  /// Creates the collection screen.
  const {{{item_label}}}CollectionScreen({super.key});

  @override
  State<{{{item_label}}}CollectionScreen> createState() =>
      _{{{item_label}}}CollectionScreenState();
}

class _{{{item_label}}}CollectionScreenState
    extends State<{{{item_label}}}CollectionScreen> {
  List<{{{item_label}}}> _items = const [];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
{{#store}}    final stored = await {{{item_noun}}}Store?.all();
    if (mounted && stored != null) setState(() => _items = stored);
{{/store}}{{^store}}    // Nothing is persisted until this app opens a store; the seed keeps the
    // first run from looking broken. Delete it once your own source of items
    // is wired in.
    if (mounted) setState(() => _items = [_seed{{{item_label}}}()]);
{{/store}}  }

  Future<void> _add() async {
    final fresh = {{{item_label}}}(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: 'New {{{item_label}}}',
      addedAt: DateTime.now(),
    );
{{#store}}    await {{{item_noun}}}Store?.add(fresh);
    await _load();
{{/store}}{{^store}}    setState(() => _items = [..._items, fresh]);
{{/store}}  }

  Future<void> _delete(String id) async {
{{#store}}    await {{{item_noun}}}Store?.remove(id);
    await _load();
{{/store}}{{^store}}    setState(() => _items = [
      for (final item in _items)
        if (item.id != id) item,
    ]);
{{/store}}  }

  void _open({{{item_label}}} item) {
{{#viewer}}    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => {{{item_label}}}ViewerScreen(item: item),
      ),
    );
{{/viewer}}{{^viewer}}    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(item.title)));
{{/viewer}}  }
{{#catalog}}
  void _browse() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (context) => const CatalogScreen()),
    );
  }
{{/catalog}}
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: CarinaAppBar(
        title: l10n.appTitle,
{{#catalog}}        actions: [
          IconButton(
            icon: const Icon(Icons.travel_explore),
            tooltip: l10n.browseCatalog,
            onPressed: _browse,
          ),
        ],
{{/catalog}}      ),
      floatingActionButton: CarinaFab(onPressed: _add),
      body: CollectionGrid<{{{item_label}}}>(
        items: _items,
        onOpen: _open,
        actions: (item) => [ItemAction.delete(onInvoke: () => _delete(item.id))],
        emptyState: Text(l10n.emptyCollection),
{{#guidance}}        firstCellKey: guidanceAnchor,
{{/guidance}}      ),
    );
  }
{{^store}}
  {{{item_label}}} _seed{{{item_label}}}() => {{{item_label}}}(
    id: 'sample',
    title: 'Your first {{{item_noun}}}',
    subtitle: 'Swap this for your own data',
    addedAt: DateTime.now(),
  );
{{/store}}}
