import 'package:flutter/foundation.dart';

import '../utils/carina_logger.dart';
import 'catalog_capabilities.dart';
import 'catalog_entry.dart';
import 'catalog_feed.dart';
import 'catalog_fetch_error.dart';
import 'catalog_source.dart';

/// What a reader is looking at between the tap and the items.
enum CatalogFrontPageState {
  /// Nothing has arrived yet.
  opening,

  /// The ways in are on screen; the items are still coming.
  halfOpen,

  /// The items arrived. They may still be empty or absent: a source that
  /// published ways in keeps them either way.
  open,

  /// The source's own front page could not be read.
  noRoot,

  /// The items request failed. Everything else stays.
  noItems,

  /// The front page held neither ways in nor items.
  nothingToShow,
}

/// The requests one open of a source costs, and the six states they produce.
///
/// One injected collaborator and no singletons: the source answers the root,
/// the capability record and the items.
class CatalogFrontPageController extends ChangeNotifier {
  /// Opens [sourceUrl] through [source].
  ///
  /// [savedTitle] is the saved record's own title, which stands in until the
  /// root response says what the source is called — which is why no state is
  /// ever anonymous. [holdsItem] decides which rows are items rather than ways
  /// in. [rememberPrimaryWayIn] is told the way in a walk found, so the walk
  /// runs once per source rather than once per open; null where the app keeps
  /// no record.
  CatalogFrontPageController(
    this._source, {
    required this.sourceUrl,
    required String savedTitle,
    this.holdsItem = entryOffersAcquisition,
    this.rememberPrimaryWayIn,
  }) : _sourceTitle = savedTitle;

  final CatalogSource _source;

  /// The source's own front-page address.
  final String sourceUrl;

  /// Which rows are items rather than ways in.
  final CatalogEntryPredicate holdsItem;

  /// Told the address a walk found, for the app to write into its record.
  final Future<void> Function(String sourceUrl, String wayIn)?
  rememberPrimaryWayIn;

  CatalogFrontPageState _state = CatalogFrontPageState.opening;
  CatalogFeed? _root;
  CatalogFeed? _items;
  List<CatalogEntry> _waysIn = const [];
  String? _primaryWayIn;

  /// The way in the items are being asked of right now. Unlike [_primaryWayIn]
  /// it is set before the request, because a request that fails is the one the
  /// failure sentence has to name.
  String? _askedWayIn;
  String _sourceTitle;
  CatalogFetchError? _rootError;
  CatalogFetchError? _itemError;
  CatalogCapabilities? _capabilities;
  bool _disposed = false;

  /// Which of the six states this open is in.
  CatalogFrontPageState get state => _state;

  /// The source's own front-page response, or null until it arrives.
  CatalogFeed? get root => _root;

  /// The response the front page's items came from, or null.
  CatalogFeed? get items => _items;

  /// The rows of the root that lead further into this source.
  List<CatalogEntry> get waysIn => _waysIn;

  /// Why the root could not be read, or null.
  CatalogFetchError? get rootError => _rootError;

  /// Why the items could not be read, or null.
  CatalogFetchError? get itemError => _itemError;

  /// This source's record, read once per open and after the root fetch. Null
  /// until then, which is what keeps a screen from saying anything about a
  /// source it has not yet asked.
  CatalogCapabilities? get capabilities => _capabilities;

  /// The saved record's title until the root arrives and the source's own
  /// title replaces it.
  String get sourceTitle => _sourceTitle;

  /// True when the root listed items itself, so no way in stands behind what
  /// is on screen.
  bool get rootListsItems => _items != null && identical(_items, _root);

  /// The address the items on the front page came from: the way in the record
  /// names, or the one the walk found. Null while that is still being decided,
  /// and on a source whose root lists its items itself.
  String? get primaryWayInUrl => _primaryWayIn;

  /// The title of the way in the items came from, or null while a walk is
  /// still running and where the recorded address matches no way in. Carina
  /// never names a way in it has not confirmed.
  String? get primaryWayInTitle => _titleOfWayIn(_primaryWayIn);

  /// The title of the way in a failed items request was asking, for the
  /// sentence that names what would not open.
  String? get failedWayInTitle => _titleOfWayIn(_askedWayIn);

  String? _titleOfWayIn(String? href) {
    if (href == null) return null;
    final target = Uri.tryParse(href);
    for (final entry in _waysIn) {
      final link = entry.navigationLink;
      if (link == null) continue;
      if (Uri.tryParse(link.href) == target) return entry.title;
    }
    return null;
  }

  /// Opens the source's front page from the top.
  ///
  /// A fresh open owns no earlier failure: the way in a previous open asked
  /// for is what a failure sentence names, and leaving it set tells a reader
  /// whose *root* failed that the source would not open some shelf.
  Future<void> load() async {
    _state = CatalogFrontPageState.opening;
    _rootError = null;
    _itemError = null;
    _askedWayIn = null;
    _notify();
    // The record first, because the root request is what spends its timeout:
    // a source recorded as slow gets the seconds it was recorded with, and
    // the source joins the two into one request either way.
    final capabilities = _capabilities = await _probe();
    if (_disposed) return;
    final CatalogFeed root;
    try {
      root = await _source.fetch(Uri.parse(sourceUrl), caps: capabilities);
    } on Object catch (error) {
      _rootError = _typed(error, sourceUrl);
      _state = CatalogFrontPageState.noRoot;
      return _notify();
    }
    if (_disposed) return;
    _root = root;
    _sourceTitle = root.title;
    _waysIn = [
      for (final entry in root.entries)
        if (_isWayIn(entry)) entry,
    ];

    // The root lists items itself: no second request, and no way in to name.
    if (root.entries.any(holdsItem)) {
      _items = root;
      _state = CatalogFrontPageState.open;
      return _notify();
    }
    // Neither ways in nor items. This is the only route to nothingToShow.
    if (_waysIn.isEmpty) {
      _state = CatalogFrontPageState.nothingToShow;
      return _notify();
    }

    // The ways in are live already, and so are the slots beside them.
    _state = CatalogFrontPageState.halfOpen;
    _notify();
    await _loadItems();
  }

  /// The one retry the "no items" state offers. It never re-fetches the root.
  Future<void> retryItems() => _loadItems();

  /// This source's record, or the stranger's answers where it could not be
  /// read at all.
  ///
  /// Nothing about a record is allowed to stop a source being browsed: a
  /// locked database, a document this build cannot read, a probe that would
  /// not answer — each leaves the careful answer to every question and the
  /// source still opens.
  Future<CatalogCapabilities> _probe() async {
    try {
      return await _source.probe(Uri.parse(sourceUrl));
    } on Object catch (error) {
      CarinaLogger.warning(
        'no record for $sourceUrl — stranger',
        channel: 'CATALOG',
        error: error,
      );
      return CatalogCapabilities.stranger;
    }
  }

  Future<void> _loadItems() async {
    final capabilities = _capabilities ??= await _probe();
    if (_disposed) return;
    _itemError = null;
    try {
      final recorded = capabilities.primaryWayIn;
      if (recorded != null) {
        _askedWayIn = _primaryWayIn = recorded;
        _items = await _source.fetch(Uri.parse(recorded), caps: capabilities);
      } else {
        await _walkWaysIn(capabilities);
      }
    } on Object catch (error) {
      if (_disposed) return;
      _itemError = _typed(error, _askedWayIn ?? sourceUrl);
      // The ways in, the search slot and the pills stay on screen.
      _state = CatalogFrontPageState.noItems;
      return _notify();
    }
    if (_disposed) return;
    // [_items] may be null or empty: a source that published ways in still has
    // them, and carina does not call that nothing.
    _state = CatalogFrontPageState.open;
    _notify();
  }

  /// The stranger's path, and only the stranger's: one request per way in
  /// until one holds items, written back so it runs once per source.
  Future<void> _walkWaysIn(CatalogCapabilities capabilities) async {
    for (final entry in _waysIn) {
      final link = entry.navigationLink;
      if (link == null) continue;
      _askedWayIn = link.href;
      final feed = await _source.fetch(
        Uri.parse(link.href),
        caps: capabilities,
      );
      if (feed.entries.any(holdsItem)) {
        _items = feed;
        _primaryWayIn = link.href;
        // The app's write, not ours: a locked database is no reason to tell
        // the reader the shelf would not open, with the items already in
        // hand. The cost of losing it is one more walk on the next open.
        try {
          await rememberPrimaryWayIn?.call(sourceUrl, link.href);
        } on Object catch (error) {
          CarinaLogger.warning(
            'could not record the way in for $sourceUrl',
            channel: 'CATALOG',
            error: error,
          );
        }
        return;
      }
    }
  }

  /// A fetch can outlive the screen that started it — closing a sheet to
  /// switch sources is exactly that — and a notifier that has been disposed
  /// throws when it is told about one.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// What a reader can be told about a failure. Anything the source did not
  /// name — a plugin, a bad cast, a fake in a test — is a network failure as
  /// far as this screen goes.
  CatalogFetchError _typed(Object error, String url) =>
      error is CatalogFetchError ? error : CatalogNetworkError(url);

  /// A way in is a folder of this source's own: a link out is the source's
  /// word for somewhere else, and an item is not a way in to anything.
  bool _isWayIn(CatalogEntry entry) =>
      entry.isNavigationEntry &&
      entry.opensInSource(sourceUrl) &&
      !holdsItem(entry);
}
