import 'package:flutter/foundation.dart';

import 'catalog_browse_controllers.dart';
import 'catalog_capabilities.dart';
import 'catalog_crumb.dart';
import 'catalog_crumb_stack.dart';
import 'catalog_entry.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_filter_query.dart';
import 'catalog_source.dart';
import 'catalog_status_line.dart';

/// Loads the level the reader asked for and holds what that level answered.
///
/// Level one is the source's front page and is **not** fetched here: the
/// front-page controller asks for the root once per open, so walking back into
/// it costs nothing. Everything below it — a folder, a search, a filtered
/// list, a page two — is loaded by this.
class CatalogLevels extends ChangeNotifier {
  /// Browses [stack]'s source through [source].
  ///
  /// [capabilities] is consulted on every load rather than read once, because
  /// a record that has not arrived yet must narrow nothing. [frontPageItems]
  /// answers the front page's own rows, for the one navigation that re-draws
  /// them without asking the source for anything. [onLevelLoaded] is the
  /// host's own cue that a level's list has arrived.
  CatalogLevels({
    required this.source,
    required this.controllers,
    required this.stack,
    this.capabilities = _unknownSource,
    this.frontPageItems = _noItems,
    this.onLevelLoaded,
  }) {
    final place = stack.session.placeFor(stack.rootUrl);
    if (place == null) return;
    // The two answers are given back to the controllers the address is
    // composed from and the pills are drawn from, so the restored source is
    // narrowed exactly as it was left.
    _restoredItem = stack.restoreFrom(place);
    controllers.language.setLanguage(place.language);
    controllers.kind.setKind(place.kind);
  }

  /// Where every level is asked for.
  final CatalogSource source;

  /// The controllers this browsing session runs on.
  final CatalogBrowseControllers controllers;

  /// Where the reader is, and the one write into the session.
  final CatalogCrumbStack stack;

  /// What the open source can be asked, right now.
  final CatalogCapabilities Function() capabilities;

  /// The front page's own rows, right now.
  final List<CatalogEntry> Function() frontPageItems;

  /// Told that a level's list has arrived, once per load.
  ///
  /// Nothing here owns a scroll controller, so the restore a loaded level
  /// asks for is a call back out to the host that drew the list: without it
  /// the offset a restored place is waiting on is never asked for again, and
  /// the reader comes back to the top.
  final VoidCallback? onLevelLoaded;

  static CatalogCapabilities _unknownSource() => CatalogCapabilities.stranger;

  static List<CatalogEntry> _noItems() => const [];

  CatalogFeed? _feed;
  bool _isLoading = false;
  CatalogFetchError? _error;
  bool _isLoadingNextPage = false;
  bool _disposed = false;
  bool _restored = false;
  CatalogEntry? _restoredItem;

  /// Which load is the current one. The controls that start a load — the
  /// pills, the trail — are drawn outside the body, so they stay tappable
  /// while one is in flight and two answers run two requests. A response that
  /// is not this generation's belongs to a level the reader has left.
  int _loadGeneration = 0;

  /// Set when a next page failed, so the end of the list stops asking for it
  /// on every rebuild. A refresh or a new level clears it.
  bool _nextPageFailed = false;

  /// The address of the most recent [load]. A retry or a pull-to-refresh
  /// repeats it, so a refetch reloads exactly what is on screen.
  String? _lastRequestedUrl;

  /// What the level on screen answered, or null before the first answer.
  CatalogFeed? get feed => _feed;

  /// True while a level is being asked for.
  bool get isLoading => _isLoading;

  /// Why the level on screen could not be read, or null.
  CatalogFetchError? get error => _error;

  /// True while the next page is being appended.
  bool get isLoadingNextPage => _isLoadingNextPage;

  /// The trail, front page first, ending at the open item while its page is
  /// up.
  List<CatalogCrumb> get crumbs => stack.crumbs;

  /// How many levels deep the reader is.
  int get depth => stack.depth;

  /// The title of the level on screen.
  String get title => stack.title;

  /// True where this source opened on a place this process remembered.
  bool get restoredPlace => stack.restoredPlace;

  /// The address on screen, with this session's answers composed in.
  String get currentUrl => _lastRequestedUrl ?? _filtered(stack.rootUrl);

  /// True while the front page is what the reader sees: level one, with
  /// nothing of this session's own asked for.
  bool get onFrontPage => stack.depth == 1 && _lastRequestedUrl == null;

  /// The line this level shows above its list: the kind is the depth — a way
  /// in off the front page, or deeper — or the search this level answered.
  /// Null on the front page, which has its own.
  CatalogStatusLineSpec? get statusLineSpec {
    if (stack.depth < 2) return null;
    final sourceName = stack.crumbs.first.title;
    final query = controllers.search.currentSearchQuery;
    if (query != null) {
      return CatalogStatusLineSpec(
        kind: CatalogListKind.search,
        subject: query,
        sourceName: sourceName,
      );
    }
    final here = stack.last;
    return CatalogStatusLineSpec(
      kind: stack.depth == 2 ? CatalogListKind.wayIn : CatalogListKind.crumb,
      subject: here.title,
      sourceName: sourceName,
      sourceCount: here.summary,
    );
  }

  /// Puts the open item's crumb on the trail, or takes it off again.
  void showItem(CatalogEntry? entry) {
    stack.showItem(entry);
    _notify();
  }

  /// Renames the source itself, once its root response says what it is called.
  void renameRoot(String title) {
    stack.renameRoot(title);
    _notify();
  }

  /// Puts the source back where this process left it, once: the level the
  /// deepest crumb names is asked for again, and the row whose page was open
  /// is returned for the surface to re-open. Null when there was none.
  ///
  /// The trail and the two answers were restored when this was constructed —
  /// they are needed before the first address is composed.
  CatalogEntry? restore() {
    if (_restored) return null;
    _restored = true;
    if (stack.depth > 1) load(stack.last.url);
    return _restoredItem;
  }

  /// The offset this level is waiting to be put back to, or null when there is
  /// none to apply yet.
  ///
  /// The host jumps its own list and clamps against its own extent: a restored
  /// list can be shorter than the one that was left, and a list that is still
  /// loading has no extent at all.
  double? restoreScrollOffset() {
    if (_isLoading) return null;
    if (stack.depth > 1 && _feed == null) return null;
    final offset = stack.takePendingOffset();
    return offset == null || offset <= 0 ? null : offset;
  }

  /// Asks for the list to be put back where it stands after the window changed
  /// band.
  void keepPlaceAcrossBand() => stack.keepPlaceAcrossBand();

  /// Records where the list the reader is looking at now stands, and writes it
  /// into the place.
  void trackScroll(double offset) {
    stack.trackScroll(offset);
    _remember();
  }

  void _remember() => stack.remember(
    language: controllers.language.languageCode,
    kind: controllers.kind.selected,
  );

  /// [url] with this source's two filter answers composed into its query.
  ///
  /// A filter belongs to the list, so it follows the reader — into a shelf,
  /// into an author, into a search. Every reader-initiated load goes through
  /// [load] and therefore through here. Source-supplied next hrefs do not: the
  /// source built those from a request that was already filtered, and
  /// re-composing them would only re-encode an address it handed us.
  String _filtered(String url) => CatalogFilterQuery.apply(
    baseUrl: url,
    languageCode: controllers.language.languageCode,
    kind: controllers.kind.selected,
    capabilities: capabilities(),
  );

  /// Walks into the level [entry] points at, with the source's own note on the
  /// row travelling with the crumb.
  Future<void> openEntry(CatalogEntry entry) {
    final link = entry.navigationLink;
    if (link == null) return Future.value();
    return open(link.href, entry.title, summary: entry.summary);
  }

  /// Walks into [url], which is the source's own address for it.
  ///
  /// The crumb keeps that address; what is asked for is that address with the
  /// answers composed in.
  Future<void> open(String url, String title, {String? summary}) {
    stack.push(CatalogCrumb(url: url, title: title, summary: summary));
    controllers.search.clearSearch();
    return load(url);
  }

  /// The source's own front page, with nothing of this session's own asked
  /// for. It costs no request — the root was fetched once per open.
  void returnToFrontPage() {
    stack.reset();
    controllers.search.clearSearch();
    _feed = null;
    _error = null;
    _isLoading = false;
    _lastRequestedUrl = null;
    _nextPageFailed = false;
    // Walking back to the front page costs no request, so its rows would keep
    // the marks the level below it cleared.
    controllers.ownedItems.refreshFor(frontPageItems());
    _notify();
  }

  /// Walks the trail to [index], dropping every crumb below it. The deepest
  /// crumb is the level on screen, so it is never a target.
  ///
  /// Every index reloads that crumb's own address with this session's answers
  /// composed in, because a filter follows the reader back out of a shelf as
  /// well as into one. Crumb zero is the front page, which was fetched once
  /// per open and is not asked for a second time.
  Future<void> goToCrumb(int index) {
    if (index < 0 || index >= stack.depth - 1) return Future.value();
    if (index == 0) {
      returnToFrontPage();
      return Future.value();
    }
    stack.popTo(index);
    controllers.search.clearSearch();
    return load(stack.last.url);
  }

  /// One crumb back.
  Future<void> back() => goToCrumb(stack.depth - 2);

  /// Sends [query] where the source's own search service says to send it, and
  /// makes the answer a level of its own.
  ///
  /// The crumb takes the search response's own title once it arrives — the
  /// trail prints the source's words — and keeps the query it was given when
  /// that response never arrives. Searching again from inside a search
  /// replaces that crumb rather than stacking a second one.
  Future<void> search(String query) async {
    final wasSearching = controllers.search.hasActiveSearch;
    final searchUrl = controllers.search.performSearch(query);
    if (searchUrl == null) return;

    final crumb = CatalogCrumb(url: searchUrl, title: query);
    if (wasSearching) {
      stack.replaceLast(crumb);
    } else {
      stack.push(crumb);
    }

    await load(searchUrl);
    // Only this search's own response may name its crumb: a failed load leaves
    // `_feed` holding the level the reader came from, and its title belongs to
    // another address (DEV-21 / CAT-44).
    final answered = _error == null ? _feed : null;
    if (_disposed || answered == null || stack.last.url != searchUrl) return;
    stack.replaceLast(CatalogCrumb(url: searchUrl, title: answered.title));
    _notify();
  }

  /// Leaves a search the way the reader came into it: a performed search is a
  /// crumb of its own, so clearing it walks the trail back one level and costs
  /// no request. A field opened and never used has no crumb to pop.
  void clearSearch() {
    if (controllers.search.hasActiveSearch) {
      back();
    } else {
      controllers.search.clearSearch();
    }
  }

  /// Re-asks the source's own front-page address.
  Future<void> reloadRoot() => load(stack.rootUrl);

  /// Re-asks exactly what is on screen, filters and page included.
  Future<void> reloadLast() => load(currentUrl);

  /// Asks the source for [url], narrowed by whatever is answered.
  ///
  /// An answer that empties a level is the reader's answer and stays theirs:
  /// nothing is re-asked in another language behind their back.
  Future<void> load(String url) async {
    final target = _filtered(url);
    _lastRequestedUrl = target;
    final generation = ++_loadGeneration;
    // A level starts with its paging chain intact, and at the top: the list on
    // screen is replaced, and a new one opens where every list opens.
    _nextPageFailed = false;
    _isLoadingNextPage = false;
    stack.trackScroll(0);
    // The list on screen is being replaced, so its marks go with it.
    controllers.ownedItems.clear();
    _isLoading = true;
    _error = null;
    _notify();

    try {
      final feed = await source.fetch(Uri.parse(target), caps: capabilities());
      if (_disposed || generation != _loadGeneration) return;
      _feed = feed;
      _isLoading = false;
      _notify();
      // After the rebuild it asked for, so the host's post-frame jump lands on
      // the list this response drew.
      onLevelLoaded?.call();
      // One lookup for the level, and nothing else once the response arrives.
      await controllers.ownedItems.refreshFor(feed.entries);
    } on Object catch (error) {
      if (_disposed || generation != _loadGeneration) return;
      _error = error is CatalogFetchError ? error : CatalogNetworkError(target);
      _isLoading = false;
      _notify();
    }
  }

  /// Fetches the level's next page and appends it.
  ///
  /// Deliberately touches neither [isLoading] nor [currentUrl]. The first
  /// would swap the list for a spinner and remount it at the top; the second
  /// would make a pull-to-refresh reload the newest page instead of the level.
  Future<void> loadNextPage() async {
    final next = _feed?.nextLink;
    if (next == null || _isLoadingNextPage || _nextPageFailed) return;
    // Read, never bumped: this page belongs to the level that is loaded, and a
    // load started after it is the one that decides what is on screen.
    final generation = _loadGeneration;

    _isLoadingNextPage = true;
    _notify();
    try {
      final page = await source.fetch(
        Uri.parse(next.href),
        caps: capabilities(),
      );
      if (_disposed || generation != _loadGeneration) return;
      _feed = _feed?.appendPage(page);
      _isLoadingNextPage = false;
      _notify();
      // The merged list, page one included, and no clear: the answer map is
      // replaced only once this lookup returns, so rows already marked keep
      // their mark while it is in flight.
      await controllers.ownedItems.refreshFor(_feed?.entries ?? const []);
    } on Object catch (_) {
      if (_disposed || generation != _loadGeneration) return;
      // The page already on screen is the reader's; it is not replaced by an
      // error state. The guard stops the end of the list from re-asking on
      // every rebuild.
      _isLoadingNextPage = false;
      _nextPageFailed = true;
      _notify();
    }
  }

  /// A fetch can outlive the screen that started it, and a notifier that has
  /// been disposed throws when it is told about one.
  ///
  /// Every change this source's place is made of passes through here, which is
  /// what keeps the session in step with one write path rather than a call at
  /// every mutation.
  void _notify() {
    if (_disposed) return;
    _remember();
    notifyListeners();
  }

  @override
  void dispose() {
    // A switch takes the route with it, so the last scroll is only in hand
    // here.
    _remember();
    _disposed = true;
    super.dispose();
  }
}
