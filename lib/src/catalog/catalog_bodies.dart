part of 'catalog_view.dart';

/// What this surface puts under its chrome: one [CatalogBody], built with the
/// collaborators every screen shares and the handful of things each screen
/// answers differently.
///
/// Separate from the surface's own file because it is parameter plumbing and
/// nothing else — no state, and no decision beyond which screen is asking.
extension _CatalogBodies on _CatalogViewState {
  CatalogBody body({
    required CatalogFeed? feed,
    required bool isLoading,
    required CatalogFetchError? error,
    required String sourceUrl,
    required String levelTitle,
    required Future<void> Function() onRefresh,
    List<CatalogEntry>? visibleEntries,
    VoidCallback? onRetry,
    String? failureWhat,
    VoidCallback? onBackToFrontPage,
    VoidCallback? onLoadMore,
    bool isLoadingNextPage = false,
    CatalogStatusLineSpec? statusLineSpec,
    bool canGroup = false,
  }) => CatalogBody(
    feed: feed,
    visibleEntries: visibleEntries,
    isLoading: isLoading,
    error: error,
    searchController: _spec.controllers.search,
    ownedItems: _spec.controllers.ownedItems,
    ownedLabel: _spec.ownedLabel,
    capMarkOf: _spec.capMarkOf,
    capListenable: _spec.capListenable,
    acquisition: _spec.acquisition,
    kindOf: _spec.rowKindOf,
    fileTypeOf: _spec.rowFileTypeOf,
    opensItem: _spec.holdsItem,
    opensItemPage: _spec.opensItemPage,
    imageCache: _spec.imageCache,
    sourceUrl: sourceUrl,
    sourceName: _frontPage.sourceTitle,
    levelTitle: levelTitle,
    onExampleTap: _levels.search,
    onOpenLevel: _levels.openEntry,
    onOpenItem: (entry) => unawaited(openItemPage(entry)),
    onWayOut: (link) => navigateToCrumb(
      CatalogCrumb(url: link.href, title: link.title ?? link.href),
    ),
    scrollController: _scroll,
    onRefresh: onRefresh,
    // A level's retry is its refresh: both re-issue what is on screen.
    onRetry: onRetry ?? onRefresh,
    onClearSearch: _levels.clearSearch,
    onLoadMore: onLoadMore,
    isLoadingNextPage: isLoadingNextPage,
    failureWhat: failureWhat,
    onBackToFrontPage: onBackToFrontPage,
    statusLineSpec: statusLineSpec,
    canGroup: canGroup,
    breakpoints: _spec.breakpoints,
    externalLaunch: _spec.externalLaunch,
  );

  /// The front page's own item area: the items the way in returned, with no
  /// paging of its own, and one retry that re-issues only what failed.
  Widget frontPageItems(CatalogFeed? items, CatalogFetchError? error) => body(
    feed: items,
    isLoading: false,
    error: error,
    sourceUrl: _spec.initialUrl,
    levelTitle: _frontPage.primaryWayInTitle ?? _frontPage.sourceTitle,
    onRefresh: _loadFrontPage,
    onRetry: _frontPage.state == CatalogFrontPageState.noRoot
        ? _loadFrontPage
        : _frontPage.retryItems,
    // The sentence names the way in the items were asked of. A root that
    // failed never got that far, so there it says "the front page".
    failureWhat: _frontPage.failedWayInTitle,
    // A source whose root listed its items itself published no index, so this
    // slot is the flat list the app may group. Where ways in exist, the chips
    // above are the source's own shape and carina leaves it alone.
    canGroup: _frontPage.rootListsItems,
  );

  /// The level under the trail: the list, its status line, the pills a narrow
  /// window draws above it, and the retry the failure region offers.
  Widget levelBody(BuildContext context, {required bool wide}) {
    final content = _filters.showsEmptyBoth
        ? _emptyBoth(context)
        : body(
            feed: _levels.feed,
            visibleEntries: _filters.shownEntries,
            isLoading: _levels.isLoading,
            error: _levels.error,
            sourceUrl: _levels.currentUrl,
            levelTitle: _levels.title,
            onRefresh: _levels.reloadLast,
            // Under the trail, the crumb on screen is what failed; the way
            // back is the whole trail at once, which costs no request. At
            // depth 1 the address is the way in the items came from.
            failureWhat: _levels.depth > 1
                ? _levels.title
                : _frontPage.primaryWayInTitle,
            onBackToFrontPage: _levels.returnToFrontPage,
            onLoadMore: _levels.loadNextPage,
            isLoadingNextPage: _levels.isLoadingNextPage,
            // The line belongs to a level under the trail; at the root it is
            // what the pills narrowed.
            statusLineSpec:
                _levels.statusLineSpec ??
                _filters.line(
                  languageName: _languageName(
                    context,
                    _filters.answers.languageCode,
                  ),
                ),
            canGroup: true,
          );
    final pills = wide ? null : _pills(context);
    if (pills == null) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pills,
        Expanded(child: content),
      ],
    );
  }

  /// The screen a source gives when it holds each of the two things that were
  /// asked for and nothing that is both.
  Widget _emptyBoth(BuildContext context) => CatalogFilterEmptyState(
    sourceName: _frontPage.sourceTitle,
    kindLabel: _filters.answers.kind?.displayName ?? '',
    languageName: _languageName(context, _filters.answers.languageCode) ?? '',
    lastNarrowed: _filters.answers.lastNarrowed,
    onDropLanguage: () => _filters.answerLanguage(null),
    onDropKind: () => _filters.answerKind(null),
  );

  String? _languageName(BuildContext context, String? code) =>
      code == null ? null : catalogLanguageName(context, code);
}
