import 'dart:async';

import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import '../design_system/theme/spacing.dart';
import '../l10n/language_display.dart';
import '../layout/adaptive_layout.dart';
import 'catalog_acquisition_controller.dart';
import 'catalog_body.dart';
import 'catalog_browse_spec.dart';
import 'catalog_capabilities.dart';
import 'catalog_chrome.dart';
import 'catalog_crumb.dart';
import 'catalog_crumb_stack.dart';
import 'catalog_entry.dart';
import 'catalog_entry_row.dart';
import 'catalog_failure_region.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_filter_empty_state.dart';
import 'catalog_filter_pill_row.dart';
import 'catalog_filter_slot.dart';
import 'catalog_front_page.dart';
import 'catalog_front_page_controller.dart';
import 'catalog_item_page.dart';
import 'catalog_levels.dart';
import 'catalog_open_item.dart';
import 'catalog_rail.dart';
import 'catalog_shell.dart';
import 'catalog_status_line.dart';
import 'catalog_title.dart';
import 'catalog_trail_bar.dart';

part 'catalog_bodies.dart';
part 'catalog_item_host.dart';

/// One browsing session: the trail, the filters, the search, the paging and
/// the item it has open.
///
/// It draws no frame of its own — [chrome] builds the host's, so a sheet and a
/// full-window page share this one state machine.
class CatalogView extends StatefulWidget {
  /// Browses [spec]'s source under the frame [chrome] builds.
  const CatalogView({
    required this.spec,
    required this.chrome,
    super.key,
    this.scrollController,
    this.onSwitchSource,
    this.anchorKey,
  });

  /// What this session browses, and the words carina does not own.
  final CatalogBrowseSpec spec;

  /// Builds the host's frame around this session's body.
  final CatalogChromeBuilder chrome;

  /// The host's own scroll controller, where it has one.
  final ScrollController? scrollController;

  /// Opens the list of saved sources, handed the key it hangs from. Null takes
  /// the chevron off the source's name.
  final void Function(GlobalKey anchorKey)? onSwitchSource;

  /// The host's key for the source's name, so a one-time note can point at
  /// it. Null leaves carina with a key of its own, which is all the switcher
  /// needs.
  final GlobalKey? anchorKey;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  bool _frontPageLoadStarted = false;

  /// The source name's own box, so the wide-window switcher hangs off the name
  /// that opened it. The host's where it reserved one: a note points at the
  /// name through the key the app holds, and one control wears one key.
  GlobalKey get _sourceNameKey => widget.anchorKey ?? _ownSourceNameKey;
  final GlobalKey _ownSourceNameKey = GlobalKey();

  /// The search field's own identity, kept for this surface's lifetime.
  ///
  /// The field moves between the front page's slot and the rail, and the rail
  /// reflows it into another shape when the window gets short — a keyboard
  /// over a pinned `devicePixelRatio` leaves it nothing (`fablum-4v3d`). A
  /// global key moves the element rather than remaking it, so the query being
  /// typed, the focus and the text input connection it would arrive on all
  /// survive the move.
  final GlobalKey _searchFieldKey = GlobalKey();

  /// The response whose rows have been looked up in the collection, so a
  /// rebuild does not re-ask about the same page.
  CatalogFeed? _markedItems;

  late final CatalogFrontPageController _frontPage;
  late final CatalogCrumbStack _stack;
  late final CatalogLevels _levels;
  late final CatalogFilterSlot _filters;
  late final CatalogAcquisitionController _acquisitions;

  /// The list controller this surface's entries scroll on: the host's where
  /// the host has one, and its own where it has not. One controller for both
  /// bands is what keeps a reader's place across a resize.
  ScrollController? _ownScroll;
  late final ScrollController _scroll =
      widget.scrollController ?? (_ownScroll = ScrollController());

  /// The band this surface last built in, so a window that crosses the
  /// threshold can be told to put the list back where it was.
  bool? _wasSingleColumn;

  /// The item this surface has open, and everything that belongs to it.
  final CatalogOpenItem _item = CatalogOpenItem();

  /// The item page whose crumb is on the trail. Beside a pane the grid stays
  /// live, so a reader can open a second item while the first is up.
  Object? _newestItemPage;

  CatalogBrowseSpec get _spec => widget.spec;

  @override
  void initState() {
    super.initState();
    _frontPage = CatalogFrontPageController(
      _spec.source,
      sourceUrl: _spec.initialUrl,
      savedTitle: _spec.initialTitle,
      holdsItem: _spec.holdsItem,
      rememberPrimaryWayIn: _spec.rememberPrimaryWayIn,
    );
    _stack = CatalogCrumbStack(
      session: _spec.session,
      rootUrl: _spec.initialUrl,
      rootTitle: _spec.initialTitle,
    );
    _levels = CatalogLevels(
      source: _spec.source,
      controllers: _spec.controllers,
      stack: _stack,
      capabilities: () =>
          _frontPage.capabilities ?? CatalogCapabilities.stranger,
      frontPageItems: () => _frontPage.items?.entries ?? const [],
      // A restored level is asked for without being waited on, so the list it
      // draws is the only cue that the place can be put back.
      onLevelLoaded: _applyRestoredOffset,
    );
    _filters = CatalogFilterSlot(
      _levels,
      _frontPage,
      kinds: _spec.kinds,
      kindsOf: _spec.kindsOf,
    );
    _acquisitions = CatalogAcquisitionController(
      source: _spec.source,
      capabilities: () =>
          _frontPage.capabilities ?? CatalogCapabilities.stranger,
      ownedItems: _spec.controllers.ownedItems,
      canAcquire: _spec.canAcquire,
      onAcquire: _spec.onAcquire,
      onOpenOwned: _spec.onOpenOwned,
    );

    _spec.controllers.addListener(_stateListener);
    _levels.addListener(_stateListener);
    _frontPage.addListener(_onFrontPageChanged);
    _scroll.addListener(_trackScroll);
  }

  /// One rebuild for every notifier this surface runs on.
  void _stateListener() {
    if (mounted) setState(() {});
  }

  void _trackScroll() {
    if (_scroll.hasClients) _levels.trackScroll(_scroll.offset);
  }

  /// The front page's items are rows like any other level's, so the collection
  /// is asked about them once per page, not once per rebuild.
  void _onFrontPageChanged() {
    final items = _frontPage.items;
    if (items != null && !identical(items, _markedItems)) {
      _markedItems = items;
      unawaited(_spec.controllers.ownedItems.refreshFor(items.entries));
    }
    // The root response is where a search link lives, so the source is asked
    // what it can be searched with as soon as its front page arrives — and it
    // is also where the source says what it is called.
    if (_frontPage.root != null) {
      _levels.renameRoot(_frontPage.sourceTitle);
      final record = _frontPage.capabilities;
      if (record != null) _spec.controllers.resolveSearchService(record);
    }
    _stateListener();
  }

  @override
  void didChangeDependencies() {
    // Not initState: a controller's first notification is synchronous, and the
    // listener calls setState, which the framework forbids while initState is
    // still running.
    super.didChangeDependencies();
    // Crossing a threshold is not navigation: nothing here refetches, and the
    // open item only changes hosts.
    syncItemSheet();
    // The two bands are two different scroll views, so the one the new band
    // builds starts at zero however long the controller has been attached.
    final isSingleColumn = _layout.isSingleColumn;
    if (_wasSingleColumn != null && _wasSingleColumn != isSingleColumn) {
      _levels.keepPlaceAcrossBand();
      // And put it back. Nothing else will: a crossing refetches nothing, so
      // no load finishes to carry the restore, and the new band's list would
      // stand at zero until the reader scrolled it themselves.
      _applyRestoredOffset();
    }
    _wasSingleColumn = isSingleColumn;
    if (_frontPageLoadStarted) return;

    _frontPageLoadStarted = true;
    unawaited(_loadFrontPage());
  }

  /// Opens the front page and puts the source back where this process left it:
  /// the levels restore themselves, a restored answer re-asks the front page's
  /// own items, and the item page is re-opened here because only a surface can
  /// open one.
  ///
  /// The restore waits for the front page, because the capability record
  /// arrives with it and a level asked for before it is read would be asked
  /// for unnarrowed — with the pills still showing the answers.
  Future<void> _loadFrontPage() async {
    _markedItems = null;
    await _frontPage.load();
    final restored = _levels.restore();
    _filters.applyRestoredAnswers();
    _applyRestoredOffset();
    if (mounted && restored != null) await openItemPage(restored);
  }

  /// Puts the list back where this process left it, once the level that was
  /// restored has answered.
  void _applyRestoredOffset() {
    final offset = _levels.restoreScrollOffset();
    if (offset == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(offset.clamp(0, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    // Only the controllers need unhooking: an injected one outlives this
    // surface, and disposing a notifier drops its listeners.
    _spec.controllers.removeListener(_stateListener);
    _scroll.removeListener(_trackScroll);
    _frontPage.dispose();
    _levels.dispose();
    _spec.controllers.dispose();
    disposeItemHost();
    // After the levels: their last write into the session reads this
    // controller's offset.
    _ownScroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = this.wide;
    // The rail stands at every level, so above the band the field is built
    // wherever the reader is; below it, it belongs to the front page.
    final field = wide || _levels.onFrontPage
        ? CatalogFrontPage.searchFieldFor(
            context,
            key: _searchFieldKey,
            search: _spec.controllers.search,
            onSubmitted: (query) => unawaited(_levels.search(query)),
            onCancel: _levels.clearSearch,
          )
        : null;
    final body = _levels.onFrontPage
        ? CatalogFrontPage(
            controller: _frontPage,
            onWayInTap: (entry) => unawaited(_levels.openEntry(entry)),
            itemArea: frontPageItems,
            searchField: field,
            pills: _pills(context),
            nothingToNarrow: _filters.nothingToNarrow,
            showingSearchExamples: _spec.controllers.search.showsSearchExamples,
            railHoldsSlots: wide,
          )
        : levelBody(context, wide: wide);

    return frameAround(body: body, search: field);
  }

  /// The two filter pills, or null where this source answers neither question.
  Widget? _pills(BuildContext context) {
    final offer = _filters.offer;
    if (offer == null || _filters.nothingToNarrow) return null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        CarinaSpacing.md,
        0,
        CarinaSpacing.md,
        CarinaSpacing.sm,
      ),
      child: CatalogFilterPillRow(
        offer: offer,
        sourceTitle: _frontPage.sourceTitle,
        languageAnswer: _filters.answers.languageCode,
        kindAnswer: _filters.answers.kind,
        deviceLanguageCode: _spec.deviceLanguageCode,
        kindFootnote: _spec.kindFootnote?.call(offer, _frontPage.sourceTitle),
        onLanguageChanged: _filters.answerLanguage,
        onKindChanged: _filters.answerKind,
      ),
    );
  }
}
