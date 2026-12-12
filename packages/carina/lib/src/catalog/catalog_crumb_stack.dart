import '../items/item_kind.dart';
import 'catalog_crumb.dart';
import 'catalog_entry.dart';
import 'catalog_session.dart';

/// Where the reader is inside one source, mirrored into the session this app
/// process keeps.
///
/// Synchronous, and holds no source: it owns the trail, the scroll offset of
/// the deepest crumb, the open item's crumb and the one write into
/// [CatalogSession]. That is what makes trail behaviour testable with no
/// network and no widget at all.
///
/// The offset is given to it rather than read: a list belongs to the host that
/// drew it, so the host reports where the list stands ([trackScroll]) and asks
/// where to put it back ([takePendingOffset]). Nothing here owns a scroll
/// controller, which is why this file imports no widget library.
class CatalogCrumbStack {
  /// Opens a trail on [rootUrl], titled [rootTitle] until the source's own
  /// root response says what it is called.
  CatalogCrumbStack({
    required this.session,
    required String rootUrl,
    required String rootTitle,
  }) : _stack = [CatalogCrumb(url: rootUrl, title: rootTitle)];

  /// The per-process store this source's place is mirrored into. The state
  /// that opens the source owns the instance; nothing here creates one.
  final CatalogSession session;

  final List<CatalogCrumb> _stack;

  double _offset = 0;
  double? _pendingOffset;
  CatalogCrumb? _openItem;
  CatalogEntry? _openItemEntry;
  bool _restoredPlace = false;

  /// The source's own front-page address: the key its place is kept under.
  String get rootUrl => _stack.first.url;

  /// The trail, front page first, ending at the open item while its page is
  /// up. The deepest crumb is what the reader is looking at.
  List<CatalogCrumb> get crumbs => List.unmodifiable([..._stack, ?_openItem]);

  /// How many levels deep the reader is, not counting the open item.
  int get depth => _stack.length;

  /// The title of the level on screen.
  String get title => _stack.last.title;

  /// The level on screen.
  CatalogCrumb get last => _stack.last;

  /// Where the deepest crumb's list currently stands.
  double get offset => _offset;

  /// True where this source opened on a place this process remembered.
  ///
  /// The two answers that came with it are in the controllers before the first
  /// address is composed, and the pills draw them — but only a restored
  /// *level* is re-asked with them composed in. A place left at the front page
  /// has no such level.
  bool get restoredPlace => _restoredPlace;

  /// The row whose page is open, or null. What the place remembers, because a
  /// crumb is an address and a title, and re-opening a page needs its links.
  CatalogEntry? get openItem => _openItemEntry;

  /// Puts [entry]'s own crumb at the end of the trail while its page is open,
  /// and takes it off again when [entry] is null.
  void showItem(CatalogEntry? entry) {
    _openItemEntry = entry;
    _openItem = _crumbOf(entry);
  }

  static CatalogCrumb? _crumbOf(CatalogEntry? entry) => entry == null
      ? null
      : CatalogCrumb(
          url: entry.navigationLink?.href ?? entry.id,
          title: entry.title,
          summary: entry.summary,
        );

  /// Adds [crumb] as the new deepest level.
  ///
  /// An open item becomes a level of its own first: a way out followed from an
  /// open item's page arrives here while that item still holds the end of the
  /// trail, and the trail then reads `… › the item › the way out` rather than
  /// losing the item the reader left sideways.
  void push(CatalogCrumb crumb) {
    final item = _openItem;
    if (item != null) {
      _stack.add(item);
      _openItem = null;
    }
    _stack.add(crumb);
    _offset = 0;
  }

  /// Replaces the deepest crumb with [crumb] — searching again from inside a
  /// search is one level, not two.
  void replaceLast(CatalogCrumb crumb) {
    _stack[_stack.length - 1] = crumb;
    _offset = 0;
  }

  /// Drops every crumb below [index] and returns the crumb now on screen.
  CatalogCrumb popTo(int index) {
    _stack.removeRange(index + 1, _stack.length);
    _openItem = null;
    _openItemEntry = null;
    _offset = 0;
    return _stack.last;
  }

  /// Back to the front page, with nothing of this session's own left on the
  /// trail.
  void reset() => popTo(0);

  /// Renames the source itself, once its root response says what it is called.
  ///
  /// Only crumb zero moves: a saved record's own title is the trail's business
  /// and never the source's name. A blank title and a title that changes
  /// nothing are both ignored.
  void renameRoot(String title) {
    final name = title.trim();
    if (name.isEmpty || name == _stack.first.title) return;
    _stack[0] = CatalogCrumb(url: _stack.first.url, title: name);
  }

  /// Records where the list the reader is looking at now stands.
  ///
  /// A scroll notifies nothing else here, so the offset is kept current as it
  /// happens; the caller writes it through with [remember], because a source
  /// switched away from takes its route — and its last scroll — with it.
  void trackScroll(double offset) => _offset = offset;

  /// The offset a restored place is waiting to be put back to, taken once.
  ///
  /// The host clamps it against its own list and jumps: a restored list can be
  /// shorter than the one that was left, and only the host knows how long it
  /// turned out to be.
  double? takePendingOffset() {
    final offset = _pendingOffset;
    _pendingOffset = null;
    return offset;
  }

  /// Puts the list back where it stands after the window changed band.
  ///
  /// Two bands are two different scroll views, so the one the new band builds
  /// starts at zero however long the host's controller has been attached — and
  /// what is wanted is the reader's place, not the widget that drew it.
  void keepPlaceAcrossBand() {
    if (_offset <= 0) return;
    _pendingOffset = _offset;
  }

  /// Applies the place this process left, in the constructor's stead when a
  /// host restores late. Returns the row whose page was open, or null.
  ///
  /// The crumb and the row behind it move together on every other path, so
  /// both are restored here: a crumb on its own would erase the record of the
  /// open item before the surface has re-opened its page.
  CatalogEntry? restoreFrom(CatalogPlace place) {
    _restoredPlace = true;
    if (place.crumbs.isNotEmpty) {
      _stack
        ..clear()
        ..addAll(place.crumbs);
    }
    _openItemEntry = place.openItem;
    _openItem = _crumbOf(place.openItem);
    _offset = place.offset;
    _pendingOffset = place.offset;
    return place.openItem;
  }

  /// The one write into the session: the trail, the offset, the two answers
  /// and the open item, read off the state that is live right now.
  void remember({required String? language, ItemKind? kind}) {
    session.remember(
      rootUrl,
      CatalogPlace(
        crumbs: List.of(_stack),
        offset: _offset,
        language: language,
        kind: kind,
        openItem: _openItemEntry,
      ),
    );
  }
}
