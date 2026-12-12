part of 'catalog_view.dart';

/// Where this surface puts the item it has open, and the wide window that item
/// stands in: the rail, the grid, and the pane beside them.
///
/// Above the computed threshold the item is a right-hand pane; below it, the
/// sheet every single-column host shows. Moving between the two is not
/// navigation — the same item keeps the same scroll offset across the swap —
/// and nothing here refetches anything.
extension _CatalogItemHost on _CatalogViewState {
  AdaptiveLayout get _layout =>
      AdaptiveLayout.of(context, breakpoints: _spec.breakpoints);

  /// True where this session draws a rail beside its grid.
  ///
  /// A root that would not open is the whole window's failure, with no shell
  /// to stand a rail in.
  bool get wide =>
      !_layout.isSingleColumn &&
      _frontPage.state != CatalogFrontPageState.noRoot;

  /// The frame this surface hands its host, with [body] inside it: the single
  /// column as it is on a phone, or the rail, the grid and the item's pane.
  Widget frameAround({required Widget body, required Widget? search}) {
    final crumbs = _levels.crumbs;
    // The trail and the status line sit above the grid, in that order,
    // exactly as they do in the single column.
    final level = CatalogTrailBar.above(
      crumbs: crumbs,
      onCrumbTap: goToCrumbFromTrail,
      body: body,
    );
    return widget.chrome(
      context,
      CatalogChrome(
        feed: _levels.onFrontPage ? _frontPage.root : _levels.feed,
        title: crumbs.first.title,
        hasOwnSearchField: search != null,
        stackDepth: _levels.depth,
        search: _spec.controllers.search,
        onNavigateBack: () => unawaited(_levels.back()),
        onSearchSubmitted: (query) => unawaited(_levels.search(query)),
        onActivateSearch: _spec.controllers.search.activateSearch,
        onClearSearch: _levels.clearSearch,
        // Above the band the rail holds the name and its chevron, and the key
        // they anchor with: one control, so nothing can point at two
        // different names.
        onSwitchSource: wide ? null : widget.onSwitchSource,
        anchorKey: wide ? null : _sourceNameKey,
      ),
      wide ? wideWindow(grid: level, search: search) : level,
    );
  }

  /// The rail standing beside the grid, with the item's pane where the window
  /// can hold one. A back press closes the pane before it walks the trail, and
  /// walks the trail before it leaves the catalog.
  Widget wideWindow({required Widget grid, required Widget? search}) =>
      PopScope(
        canPop: !_item.isOpen && _levels.depth <= 1,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (closeItemPane()) return;
          if (_levels.depth > 1) {
            unawaited(_levels.back());
            return;
          }
          // A back press that arrives in the frame between an item being held
          // and its sheet route being pushed: no route of its own to pop yet,
          // so this one leaves the catalog rather than swallowing the press.
          Navigator.of(context).pop(); // coverage:ignore-line
        },
        child: CatalogShell(
          breakpoints: _spec.breakpoints,
          rail: CatalogRail(
            // The same tappable name the single column puts in its title bar,
            // so the switcher opens over the rail rather than over the grid it
            // is about to change.
            name: CatalogTitle(
              name: _levels.crumbs.first.title,
              anchorKey: _sourceNameKey,
              onSwitchSource: _switchSource,
            ),
            search: search,
            pills: _pills(context),
            // A root that listed its items itself listed its levels among
            // them, and the rail would draw every one of them a second time.
            waysIn: _frontPage.rootListsItems ? const [] : _frontPage.waysIn,
            onWayInTap: _levels.openEntry,
          ),
          grid: grid,
          pane: buildItemPane(),
        ),
      );

  VoidCallback? get _switchSource {
    final open = widget.onSwitchSource;
    return open == null ? null : () => open(_sourceNameKey);
  }

  /// Walks the trail, closing the pane first: a crumb behind an open item is
  /// reachable in the wide window, and tapping it leaves the item.
  void goToCrumbFromTrail(int index) {
    closeItemPane();
    unawaited(_levels.goToCrumb(index));
  }

  /// Walks into one crumb, which is what a way out off an item page does.
  void navigateToCrumb(CatalogCrumb crumb) =>
      unawaited(_levels.open(crumb.url, crumb.title, summary: crumb.summary));

  /// The pane, or null when no item is open and when the item belongs in a
  /// sheet.
  ///
  /// Keyed by the page it holds: a scrollable keeps the position its element
  /// already has when only the controller under it changes, so without a key
  /// the second item opens part-way down the first.
  Widget? buildItemPane() {
    final page = _item.page;
    if (page == null || !_layout.hasDetail) return null;
    return KeyedSubtree(
      key: ValueKey(page),
      child: page.body(_item.paneScroll()),
    );
  }

  /// The row tap: the page the source's own response describes, or the copy
  /// the collection already holds.
  ///
  /// The crumb is bracketed on the page being up, so a way out followed from
  /// an item page leads back to the item.
  Future<void> openItemPage(CatalogEntry entry) async {
    final view = await _acquisitions.open(entry);
    if (!mounted || view == null) return;
    final page = Object();
    _newestItemPage = page;
    _levels.showItem(entry);
    try {
      await showItemHere(
        title: view.entry.title,
        body: (controller) => _itemBody(entry, view, controller),
      );
    } finally {
      // A second item opened over this one owns the trail's crumb now. Only
      // the newest page takes the crumb off again.
      if (mounted && identical(_newestItemPage, page)) _levels.showItem(null);
    }
  }

  Widget _itemBody(
    CatalogEntry row,
    CatalogItemView view,
    ScrollController? controller,
  ) {
    final error = view.error;
    if (error != null) {
      return CatalogFailureRegion(
        error: error,
        sourceName: _frontPage.sourceTitle,
        what: row.title,
        onRetry: () {
          closeItemHere();
          unawaited(openItemPage(row));
        },
        // An item the source has removed is the one ending whose button is the
        // front page, not a retry.
        onBackToFrontPage: () {
          closeItemHere();
          _levels.returnToFrontPage();
        },
      );
    }
    final transfers = _spec.acquisition?.statusListenable;
    if (transfers == null) return _itemPage(view, controller);
    // The sheet is a route of its own, so a rebuild of this surface never
    // reaches the page inside it. The page follows the transfers from in
    // here, which is the one place both hosts build it through.
    return ListenableBuilder(
      listenable: transfers,
      builder: (_, _) => _itemPage(view, controller),
    );
  }

  Widget _itemPage(CatalogItemView view, ScrollController? controller) =>
      CatalogItemPage(
        entry: view.entry,
        feed: view.feed,
        sourceName: _frontPage.sourceTitle,
        ownedItems: _spec.controllers.ownedItems,
        status:
            _spec.acquisition?.statusOf(view.entry) ??
            const CatalogAcquisitionStatus(),
        labelOf: _spec.labelOf,
        kindOf: _spec.linkKindOf,
        acquirableLinks: _spec.acquirableLinks,
        preferredLink: _spec.preferredLink,
        acquireLabel: _spec.acquireLabel,
        openLabel: _spec.openLabel,
        imageCache: _spec.imageCache,
        scrollController: controller,
        launch: _spec.externalLaunch,
        onAcquire: (link) =>
            unawaited(_acquisitions.acquire(view.entry, link, context)),
        onOpenOwned: (item) => unawaited(_spec.onOpenOwned?.call(item)),
        onNavigate: (crumb) {
          closeItemHere();
          navigateToCrumb(crumb);
        },
      );

  /// Puts the open item on screen and completes when it is closed.
  Future<void> showItemHere({
    required String title,
    required Widget Function(ScrollController? scrollController) body,
  }) {
    final opened = _item.show(CatalogItemPageSpec(title: title, body: body));
    syncItemSheet();
    _stateListener();
    return opened;
  }

  /// Takes the open item off screen, from either host.
  void closeItemHere() {
    if (_item.sheetIsUp) {
      // The sheet is a route: popping it runs the close below.
      Navigator.of(context).pop();
      return;
    }
    finishOpenItem();
  }

  /// Closes an open pane. True when an item was in one, so a back press spent
  /// here is not also spent on the trail.
  bool closeItemPane() {
    if (!_item.isOpen || _item.sheetIsUp) return false;
    finishOpenItem();
    return true;
  }

  /// Puts the item in a sheet when the window cannot hold a pane, and takes it
  /// out of one when the window grows.
  void syncItemSheet() {
    final needsSheet = _item.isOpen && !_layout.hasDetail;
    if (needsSheet == _item.sheetIsUp) return;
    _item.sheetIsUp = needsSheet;
    // Raising or dismissing a route during a build is illegal; the next frame
    // is soon enough, and the flag above keeps a second call from doubling it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (needsSheet) {
        _raiseItemSheet();
        return;
      }
      _item.dropSheetScroll();
      // The pane takes it from here; the offset was captured as it was read.
      Navigator.of(context).pop();
    });
  }

  void _raiseItemSheet() {
    final page = _item.page;
    if (page == null) return;
    _item.disposePaneScroll();
    unawaited(
      CarinaBottomSheet.show<void>(
        context: context,
        // The source's own words, never ours.
        builder: (controller) => CarinaBottomSheet(
          title: page.title,
          content: page.body(_item.sheetScroll(controller)),
        ),
      ).then((_) {
        _item
          ..dropSheetScroll()
          ..sheetIsUp = false;
        if (!mounted) return;
        // A sheet that closed because the window grew hands the item to the
        // pane. Any other close is the reader closing the item.
        if (_item.isOpen && _layout.hasDetail) {
          _stateListener();
          return;
        }
        finishOpenItem();
      }),
    );
  }

  /// Drops the open item and lets [showItemHere]'s caller finish.
  void finishOpenItem() {
    _item.finish();
    _stateListener();
  }

  /// Everything this host owns, released with the surface. Deliberately not
  /// [finishOpenItem]: a rebuild asked for from `dispose` is an error.
  void disposeItemHost() => _item.dispose();
}
