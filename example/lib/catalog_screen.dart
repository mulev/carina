import 'package:carina/catalog.dart';
import 'package:carina/items.dart';
import 'package:carina/opds.dart';
import 'package:flutter/material.dart';

import 'plant.dart';
import 'l10n/app_localizations.dart';

/// The remote source this app browses.
///
/// Carina does none of the talking: the dialect is the app's choice, and
/// `OpdsCatalogSource` is the one carina ships. Point this at your own feed.
const catalogFrontPage = 'https://example.org/opds';

/// Browses [catalogFrontPage] with carina's catalog chrome.
///
/// The session state — where the reader is, what they searched, which rows
/// the collection already holds — lives in the controllers below. The
/// catalog surface owns them from the moment the spec hands them over and
/// disposes them with itself, as `CatalogBrowseSpec.controllers` documents;
/// this screen only builds them.
class CatalogScreen extends StatefulWidget {
  /// Opens the catalog over [source].
  const CatalogScreen({super.key, this.source});

  /// Where the rows come from, or null for carina's OPDS reader on
  /// [catalogFrontPage]. An app that speaks another dialect passes its own.
  final CatalogSource? source;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _session = CatalogSession();
  late final _source = widget.source ?? OpdsCatalogSource();
  late final _controllers = CatalogBrowseControllers(
    // Nothing is owned until this app looks its collection up here.
    ownedItemLookup: (entries) async => List.filled(entries.length, null),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return CatalogPage(
      spec: CatalogBrowseSpec(
        source: _source,
        initialUrl: catalogFrontPage,
        initialTitle: l10n.browseCatalog,
        session: _session,
        controllers: _controllers,
        kinds: ItemKindRegistry(plantKinds.values.toList()),
        // What a row says it is, in the source's own vocabulary. An empty set
        // means "no kind declared", which the chrome renders as unfiltered.
        kindsOf: (entry) => const {},
        labelOf: (link) => link.title ?? link.type ?? '',
        acquireLabel: l10n.catalogAcquire,
        openLabel: l10n.catalogOpen,
      ),
    );
  }
}
