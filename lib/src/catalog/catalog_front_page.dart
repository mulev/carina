import 'package:flutter/material.dart';

import '../design_system/components/search_field.dart';
import '../design_system/components/skeleton_row.dart';
import '../design_system/theme/spacing.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_entry.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_front_page_controller.dart';
import 'catalog_search_controller.dart';
import 'catalog_status_line.dart';
import 'catalog_ways_in_row.dart';

/// A source's own table of contents, with its items already under it.
///
/// Assembles, in this order: the search slot, the ways in, the pill slot, the
/// status line, and the item area. A slot is drawn where the host gave one and
/// takes no room where it did not.
class CatalogFrontPage extends StatelessWidget {
  /// Draws the front page [controller] opened.
  const CatalogFrontPage({
    required this.controller,
    required this.onWayInTap,
    required this.itemArea,
    super.key,
    this.searchField,
    this.pills,
    this.nothingToNarrow = false,
    this.showingSearchExamples = false,
    this.railHoldsSlots = false,
  });

  /// The requests one open of this source cost, and the state they produced.
  final CatalogFrontPageController controller;

  /// Walks into one way in.
  final void Function(CatalogEntry wayIn) onWayInTap;

  /// True in the wide window, where the standing rail holds the search field,
  /// the ways in and the pills: this screen then draws the line and the items
  /// alone, and no slot is drawn twice.
  final bool railHoldsSlots;

  /// The host's own list body, given this screen's items and its failure. The
  /// front page does not re-list rows: covers, taps and the failure region
  /// stay with the body the host builds for every other level.
  final Widget Function(CatalogFeed? items, CatalogFetchError? error) itemArea;

  /// The search field, drawn where it is given and nowhere else.
  final Widget? searchField;

  /// The field for [searchField], where the source publishes a search service.
  /// Null where it publishes none: a field that cannot search is worse than no
  /// field.
  ///
  /// Focusing it is what opens the search, which is what puts the source's own
  /// example queries where the items were.
  static Widget? searchFieldFor(
    BuildContext context, {
    required CatalogSearchController search,
    required ValueChanged<String> onSubmitted,
    required VoidCallback onCancel,
    Key? key,
  }) {
    if (!search.hasSearchService) return null;
    return Focus(
      key: key,
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) {
        if (hasFocus) search.activateSearch();
      },
      child: CarinaSearchField(
        // The session owns the query text: the field moves between this page
        // and the rail, and a clear has to empty what survives the move.
        controller: search.textController,
        hint: context.carinaL10n.catalogSearchHint,
        // Carina's own word, not the platform's: an app that replaces carina's
        // strings expects its own vocabulary on a carina surface, and
        // `MaterialLocalizations` is outside that replacement.
        cancelLabel: context.carinaL10n.commonCancel,
        onChanged: (_) {},
        onSubmitted: onSubmitted,
        onCancel: onCancel,
      ),
    );
  }

  /// The filter pills.
  final Widget? pills;

  /// True where this source answers neither filter question, which is the one
  /// thing the line under the ways in says instead of naming the way in.
  final bool nothingToNarrow;

  /// True while the item area is the source's own example queries rather than
  /// a list. Then this screen is the field and the examples: the ways in, the
  /// pills and the status line all describe a list that is no longer there.
  final bool showingSearchExamples;

  static const int _skeletonRows = 6;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => switch (controller.state) {
      // The host swaps the whole body for the failure region.
      CatalogFrontPageState.noRoot => itemArea(null, controller.rootError),
      CatalogFrontPageState.nothingToShow => _nothingToShow(context),
      CatalogFrontPageState.opening => _layout(
        waysIn: const CatalogWaysInRow.skeleton(),
        items: _skeleton(),
        slotsLive: false,
      ),
      CatalogFrontPageState.halfOpen => _layout(
        waysIn: _waysInRow(),
        items: _skeleton(),
        slotsLive: true,
      ),
      CatalogFrontPageState.open => _layout(
        waysIn: _waysInRow(),
        items: itemArea(controller.items, null),
        slotsLive: true,
        bodyIsTheItemArea: true,
      ),
      CatalogFrontPageState.noItems => _layout(
        waysIn: _waysInRow(),
        items: itemArea(null, controller.itemError),
        slotsLive: true,
        bodyIsTheItemArea: true,
      ),
    },
  );

  Widget _layout({
    required Widget? waysIn,
    required Widget items,
    required bool slotsLive,
    bool bodyIsTheItemArea = false,
  }) {
    // The slots that describe a list: all of them stand down for the examples,
    // and all of them move into the rail on a wide window.
    //
    // The examples are drawn by the item area, so the stand-down only applies
    // where this screen is drawing it. In the half-open state the body is the
    // skeleton, and a field over six grey rows with nothing above them is a
    // screen that says less, not more.
    final chrome =
        !(showingSearchExamples && bodyIsTheItemArea) && !railHoldsSlots;
    final line = slotsLive && chrome ? _statusLine() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (slotsLive && !railHoldsSlots && searchField != null)
          // The field is inset like the line under it: a host's sheet gives
          // this column no horizontal padding at all, so a bare slot puts the
          // hint and the cancel control on the screen's own edges.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.md),
            child: searchField,
          ),
        if (waysIn != null && chrome)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.sm),
            child: waysIn,
          ),
        if (slotsLive && chrome && pills != null) pills!,
        if (line != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              CarinaSpacing.md,
              0,
              CarinaSpacing.md,
              CarinaSpacing.sm,
            ),
            child: line,
          ),
        Expanded(child: items),
      ],
    );
  }

  /// The chips, unless the source's own list is already on screen: a root that
  /// listed its items itself listed its levels among them, and the row would
  /// draw every one of them a second time.
  Widget? _waysInRow() => controller.rootListsItems
      ? null
      : CatalogWaysInRow(waysIn: controller.waysIn, onTap: onWayInTap);

  /// The line is for a list a way in stands behind. A front page whose root
  /// listed items itself has no way in to name, and the grammar has no row for
  /// one — inventing a sentence there would be carina putting words in the
  /// source's mouth.
  Widget? _statusLine() {
    if (controller.rootListsItems || controller.waysIn.isEmpty) return null;
    final wayIn = controller.primaryWayInTitle;
    return CatalogStatusLine(
      spec: wayIn == null
          ? null
          : CatalogStatusLineSpec(
              kind: CatalogListKind.frontPage,
              subject: wayIn,
              nothingToNarrow: nothingToNarrow,
            ),
    );
  }

  Widget _skeleton() => ExcludeSemantics(
    child: ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.sm),
      itemCount: _skeletonRows,
      itemBuilder: (_, _) => const CarinaSkeletonRow(),
    ),
  );

  Widget _nothingToShow(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(CarinaSpacing.lg),
      child: Text(
        context.carinaL10n.catalogNothingToShow(controller.sourceTitle),
        textAlign: TextAlign.center,
      ),
    ),
  );
}
