import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../images/remote_image_cache.dart';
import '../items/carina_item.dart';
import '../items/item_kind.dart';
import '../items/item_kind_registry.dart';
import '../layout/carina_breakpoints.dart';
import '../services/external_link_launcher.dart';
import 'catalog_acquisition_row.dart';
import 'catalog_browse_controllers.dart';
import 'catalog_entry.dart';
import 'catalog_entry_row.dart';
import 'catalog_filter_pill_row.dart';
import 'catalog_item_page.dart';
import 'catalog_link.dart';
import 'catalog_row_acquisition.dart';
import 'catalog_session.dart';
import 'catalog_source.dart';

/// Everything one browsing session is configured with: the source, the
/// collection it is compared against, and the words carina does not own.
///
/// One value rather than the same two dozen parameters on the session and on
/// both of its hosts. An app builds it once per open and hands it to whichever
/// host it mounts.
@immutable
class CatalogBrowseSpec {
  /// Describes a session browsing [initialUrl] through [source].
  const CatalogBrowseSpec({
    required this.source,
    required this.initialUrl,
    required this.initialTitle,
    required this.session,
    required this.controllers,
    required this.kinds,
    required this.kindsOf,
    required this.labelOf,
    required this.acquireLabel,
    required this.openLabel,
    this.holdsItem = entryOffersAcquisition,
    this.opensItemPage,
    this.rememberPrimaryWayIn,
    this.ownedLabel,
    this.capMarkOf,
    this.capListenable,
    this.acquisition,
    this.rowKindOf,
    this.rowFileTypeOf,
    this.linkKindOf,
    this.acquirableLinks,
    this.preferredLink,
    this.canAcquire,
    this.onAcquire,
    this.onOpenOwned,
    this.imageCache,
    this.deviceLanguageCode,
    this.kindFootnote,
    this.breakpoints = const CarinaBreakpoints(),
    this.externalLaunch = launchUrl,
  });

  /// Where every level is asked for.
  final CatalogSource source;

  /// The source's own front-page address.
  final String initialUrl;

  /// The saved record's title, until the root response says otherwise.
  final String initialTitle;

  /// The per-process store a host mirrors its place into. Handed in by the one
  /// place a source is mounted; a host never makes one.
  final CatalogSession session;

  /// The controllers this session runs on. Disposed with the surface, which
  /// drops only the ones the set itself created.
  final CatalogBrowseControllers controllers;

  /// The kinds the app declares.
  final ItemKindRegistry kinds;

  /// What a row declares itself to be.
  final CatalogEntryKinds kindsOf;

  /// Which rows are items rather than ways in.
  final CatalogEntryPredicate holdsItem;

  /// Which rows' own navigation link is that item's page rather than a level
  /// of its own.
  ///
  /// The narrower half of [holdsItem]: it decides whether a response published
  /// ways in at all, and whether a row keeps the source's own note. A source
  /// whose item rows link sideways — to the author's other books — publishes
  /// ways in by that signal, and its list stays in the order it sent. Null
  /// leaves both to [holdsItem].
  final CatalogEntryPredicate? opensItemPage;

  /// Told the way in a discovery walk found, for the app to write into the
  /// record it keeps for this source.
  ///
  /// Null where the app keeps no record. Without it the walk runs on every
  /// open instead of once per source.
  final Future<void> Function(String sourceUrl, String wayIn)?
  rememberPrimaryWayIn;

  /// The app's word for an acquisition link's media type.
  final CatalogLinkLabel labelOf;

  /// The app's kind for a row, drawn as the row's chip.
  final ItemKind? Function(CatalogEntry entry)? rowKindOf;

  /// The app's word for the file a row offers, drawn beside the kind chip.
  /// Null draws none, which is an app whose rows name no file.
  final String? Function(CatalogEntry entry)? rowFileTypeOf;

  /// The app's kind for an acquisition link, drawn on the item page.
  final CatalogLinkKind? linkKindOf;

  /// Which of a source's acquisition links this app can take at all. Null
  /// offers every one the source published.
  final CatalogAcquirableLinks? acquirableLinks;

  /// Which link an item page's own button takes.
  final CatalogPreferredLink? preferredLink;

  /// What an owned row is marked with, in the app's words.
  final String? ownedLabel;

  /// What a row the app's own cap refuses is marked with, in the app's words.
  /// Null is an app with no cap, which marks nothing.
  final CatalogCapMarkOf? capMarkOf;

  /// The cap itself, as something to listen to: a cap that moves while a level
  /// is on screen re-marks the rows already drawn.
  final Listenable? capListenable;

  /// How this surface's acquisitions are read and acted on.
  final CatalogRowAcquisition? acquisition;

  /// What an item page's primary button says while the item is not held.
  final String acquireLabel;

  /// What it says once the collection holds the item.
  final String openLabel;

  /// Whether the reader may acquire at all — an entitlement gate the app
  /// supplies. Null allows every acquire.
  final Future<bool> Function(BuildContext context)? canAcquire;

  /// Runs the acquire. Null on a surface that only browses.
  final Future<void> Function(CatalogEntry entry, CatalogLink link)? onAcquire;

  /// Opens the copy the collection already holds.
  final Future<void> Function(CarinaItem item)? onOpenOwned;

  /// Where remote covers are read through. Null draws generated art.
  final RemoteImageCache? imageCache;

  /// The device's language, which decides the row the language picker opens
  /// on and nothing else.
  final String? deviceLanguageCode;

  /// A line under the kind picker's list, in the app's words, read off what
  /// this source can be asked and what it is called.
  ///
  /// Null draws none — carina knows nothing about formats a source does or
  /// does not hold, and an app that says something about one says it here.
  final CatalogKindFootnote? kindFootnote;

  /// The thresholds this session's bands are read from.
  final CarinaBreakpoints breakpoints;

  /// Overrides the platform launcher in tests.
  final ExternalUrlLaunch externalLaunch;
}
