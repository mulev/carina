import 'package:flutter/widgets.dart';

import 'catalog_feed.dart';
import 'catalog_search_controller.dart';

/// Builds a host frame around the catalog's [body].
///
/// The sheet host returns a sheet; the page host returns a scaffold. Neither
/// owns catalog state — they read the [CatalogChrome] handed to them.
typedef CatalogChromeBuilder =
    Widget Function(BuildContext context, CatalogChrome chrome, Widget body);

/// One frame's worth of browsing state, handed to the host on every build.
@immutable
class CatalogChrome {
  /// Describes the frame around one build of a browsing session.
  const CatalogChrome({
    required this.feed,
    required this.title,
    required this.stackDepth,
    required this.search,
    required this.onNavigateBack,
    required this.onSearchSubmitted,
    required this.onActivateSearch,
    required this.onClearSearch,
    this.onSwitchSource,
    this.anchorKey,
    this.hasOwnSearchField = false,
  });

  /// True where the screen under this frame draws a search field of its own —
  /// the front page's. The header then neither offers a search icon nor turns
  /// into a field: one screen, one place to type.
  final bool hasOwnSearchField;

  /// What the level on screen answered, or null while the first load is in
  /// flight or failed.
  final CatalogFeed? feed;

  /// The source's own name, at every depth: where the reader is inside it is
  /// the trail's to say, not the header's.
  final String title;

  /// 1 at the front page; one more per level the reader opened.
  final int stackDepth;

  /// This session's search field state.
  final CatalogSearchController search;

  /// Walks one crumb back.
  final VoidCallback onNavigateBack;

  /// Sends a typed query.
  final ValueChanged<String> onSearchSubmitted;

  /// Opens the header's own search field.
  final VoidCallback onActivateSearch;

  /// Leaves the search.
  final VoidCallback onClearSearch;

  /// Opens the list of saved sources, handed the key its presentation hangs
  /// from. Null draws the name without a chevron.
  final void Function(GlobalKey anchorKey)? onSwitchSource;

  /// The key the title puts on the name, and the one the switcher hangs from.
  final GlobalKey? anchorKey;

  /// Whether the header's own field is open.
  bool get isSearchActive => search.isSearchActive;

  /// Whether the header offers to start a search.
  bool get canSearchFromHeader => search.hasSearchService && !hasOwnSearchField;

  /// Whether the header itself is the field being typed into.
  bool get isHeaderSearchActive => isSearchActive && !hasOwnSearchField;
}
