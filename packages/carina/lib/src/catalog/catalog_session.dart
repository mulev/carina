import 'package:flutter/foundation.dart';

import '../items/item_kind.dart';
import 'catalog_crumb.dart';
import 'catalog_entry.dart';

/// Where one source was left: the trail, the scroll offset of the deepest
/// crumb, the two filter answers, and the open item if there is one. Five
/// pieces, and nothing else.
@immutable
class CatalogPlace {
  /// Records one source's place.
  const CatalogPlace({
    required this.crumbs,
    this.offset = 0,
    this.language,
    this.kind,
    this.openItem,
  });

  /// Crumbs are addresses inside one source and never cross: each carries the
  /// level's address and the source's own title for it.
  final List<CatalogCrumb> crumbs;

  /// Of the deepest crumb only. Walking back overwrites it with the new
  /// deepest crumb's offset, which is 0 until that list is scrolled.
  final double offset;

  /// Null means the language pill is unanswered. The two answers live here and
  /// nowhere else: one object remembers the trail and the answers together,
  /// because a trail restored without its answers is a different screen.
  final String? language;

  /// Null means the kind pill is unanswered.
  final ItemKind? kind;

  /// The row whose page is open, or null when none is. Written when the page
  /// opens, cleared when it closes.
  final CatalogEntry? openItem;
}

/// Holds, per source address, the place this app process left that source in.
///
/// Nothing here reaches disk: a cold launch opens the last-used source at its
/// front page with both pills unanswered, which is exactly what an empty map
/// gives for free.
///
/// There is no singleton and no lookup function. The state that opens a source
/// constructs one instance and hands it in, so no route can create its own and
/// lose the place on the next rebuild. A test writes `CatalogSession()` and
/// gets a clean one.
class CatalogSession {
  final Map<String, CatalogPlace> _places = {};

  /// The place [sourceUrl] was left in this session, or null if this process
  /// has never opened it — in which case the caller opens its front page,
  /// unfiltered, with a one-crumb trail.
  CatalogPlace? placeFor(String sourceUrl) => _places[sourceUrl];

  /// Replaces the remembered place for [sourceUrl]. Called on every change
  /// a place is made of: a crumb pushed or popped, the list scrolled, a pill
  /// answered, an item opened or closed.
  void remember(String sourceUrl, CatalogPlace place) {
    _places[sourceUrl] = place;
  }
}
