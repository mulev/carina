import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../collection/cards/carina_item_row.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../images/remote_image_cache.dart';
import '../items/cover_source.dart';
import '../items/item_kind.dart';
import '../l10n/language_display.dart';
import '../services/external_link_launcher.dart';
import 'catalog_entry.dart';
import 'catalog_link.dart';

/// What one row's acquisition looks like at this moment.
///
/// The app's own download manager answers it per row and carina draws the
/// answer. Everything defaults to nothing in flight, so a surface with no
/// acquisition wired in says `const CatalogAcquisitionStatus()`.
@immutable
final class CatalogAcquisitionStatus {
  /// A transfer in whatever state the app's download manager reports.
  const CatalogAcquisitionStatus({
    this.isAcquiring = false,
    this.progress = 0,
    this.failed = false,
    this.canCancel = false,
  });

  /// Whether a transfer for this row is running.
  final bool isAcquiring;

  /// How far it has got, 0.0 to 1.0.
  final double progress;

  /// Whether it ended in a failure the reader can retry or dismiss.
  final bool failed;

  /// Whether this transfer registered a cancel hook.
  final bool canCancel;
}

/// Reads the acquisition state of one row.
typedef CatalogAcquisitionStatusOf =
    CatalogAcquisitionStatus Function(CatalogEntry entry);

/// Reads the mark an app's own cap puts on one row, in the app's words.
///
/// Answers null where the cap allows this row, and an app with no cap at all
/// hands the row no reader.
typedef CatalogCapMarkOf = String? Function(CatalogEntry entry);

/// One entry as a list row carrying its acquisition state.
///
/// Deciding *what a row is* and deciding *which entries are rows* are
/// different questions, and only this one needs the launcher and the
/// acquisition state.
class CatalogEntryRow extends StatelessWidget {
  /// Draws [entry] as a row.
  const CatalogEntryRow({
    required this.entry,
    required this.onOpenItem,
    required this.onOpenLevel,
    super.key,
    this.isLinkOut = false,
    this.isOwned = false,
    this.ownedLabel,
    this.capMarkOf,
    this.capListenable,
    this.kind,
    this.fileType,
    this.status = const CatalogAcquisitionStatus(),
    this.onRetry,
    this.onDismiss,
    this.onCancel,
    this.onWayOut,
    this.imageCache,
    this.opensItem = entryOffersAcquisition,
    this.opensItemPage,
    this.retryTooltip,
    this.retrySemanticLabel,
    this.cancelLabel,
    this.externalLaunch = launchUrl,
  });

  /// The row the source published.
  final CatalogEntry entry;

  /// True where the row's own link leaves the source's origin: it then opens
  /// the system browser rather than another level.
  final bool isLinkOut;

  /// Whether the collection already holds this row's item. The mark itself is
  /// [ownedLabel] — a word carina does not own.
  final bool isOwned;

  /// What an owned row is marked with, in the app's words. Null draws no mark
  /// even where [isOwned] is true.
  final String? ownedLabel;

  /// What a row the app's own cap refuses is marked with, in the app's words.
  /// Null — the default — draws no cap mark at all, which is what an app
  /// without a cap passes.
  final CatalogCapMarkOf? capMarkOf;

  /// The cap itself, as something to listen to. The mark is re-read whenever
  /// it fires, so a cap that moves while the list is on screen re-marks the
  /// rows already drawn. Null reads [capMarkOf] once per build of this row.
  final Listenable? capListenable;

  /// What the app says this row is. Null draws no kind chip.
  final ItemKind? kind;

  /// The row's own word for the file it offers — the source's own title for
  /// it where it wrote one. Null draws no file word, which is what a row
  /// whose files live a level down has to say.
  final String? fileType;

  /// This row's acquisition, right now.
  final CatalogAcquisitionStatus status;

  /// Opens the item page for this row.
  final void Function(CatalogEntry entry) onOpenItem;

  /// Walks into the level this row points at.
  final void Function(CatalogEntry entry) onOpenLevel;

  /// Retries a failed acquisition.
  final VoidCallback? onRetry;

  /// Dismisses a failed acquisition.
  final VoidCallback? onDismiss;

  /// Cancels a running acquisition. Null shows no cancel affordance.
  final VoidCallback? onCancel;

  /// Opens the way out a subject chip carries. Null leaves the chips
  /// decorative.
  final void Function(CatalogLink link)? onWayOut;

  /// Where a remote cover's bytes are read through.
  final RemoteImageCache? imageCache;

  /// Whether this row opens an item page rather than a level.
  final CatalogEntryPredicate opensItem;

  /// Whether this row's own navigation link is that item's page rather than a
  /// level. Null leaves the question to [opensItem]; where an app answers it,
  /// a row that links sideways keeps the source's note even though it offers
  /// a file.
  final CatalogEntryPredicate? opensItemPage;

  /// Tooltip on the retry affordance, in the app's words.
  final String? retryTooltip;

  /// Announced for the retry affordance. Null announces [retryTooltip], which
  /// is what an app with one word for both gets.
  final String? retrySemanticLabel;

  /// Announced for the cancel affordance, in the app's words.
  final String? cancelLabel;

  /// Overrides the platform launcher in tests.
  final ExternalUrlLaunch externalLaunch;

  VoidCallback? _tapHandler() {
    if (isLinkOut) {
      final href = entry.navigationLink!.href;
      return () => launchExternalWebUrl(href, launch: externalLaunch);
    }
    // Files first: a row can carry both an acquisition link and a
    // `kind=navigation` "more by this author" link, and testing navigation
    // first would turn every one of them into a level.
    if (opensItem(entry)) return () => onOpenItem(entry);
    if (entry.isNavigationEntry) return () => onOpenLevel(entry);
    return null;
  }

  /// Chips the source published a way out for, keyed by the label the row
  /// draws. A chip whose subject has no way out stays decorative.
  Map<String, VoidCallback> _subjectActions() {
    final open = onWayOut;
    if (open == null) return const {};
    return {
      for (final subject in entry.subjects)
        if (entry.wayOutFor(subject) case final link?)
          subject.displayLabel: () => open(link),
    };
  }

  /// The one mark this row carries, with the colour that says which it is.
  ///
  /// Owned first: a row the collection already holds is not an acquisition, so
  /// the app's cap has nothing to say about it. One source for the mark,
  /// because the words drawn and the words announced are the same words.
  (String, Color)? _mark(CarinaColorScheme colors) {
    if (isOwned) {
      final held = ownedLabel;
      return held == null ? null : (held, colors.tertiaryLabel);
    }
    final capped = capMarkOf?.call(entry);
    return capped == null ? null : (capped, colors.primary);
  }

  @override
  Widget build(BuildContext context) {
    final cap = capListenable;
    if (cap == null) return _row(context);
    // The cap moves under the row: an item acquired from another surface
    // changes what the app allows while this list is on screen, so a mark read
    // once would be stale by the time the reader looks at it.
    return ListenableBuilder(
      listenable: cap,
      builder: (context, _) => _row(context),
    );
  }

  Widget _row(BuildContext context) {
    final url = entry.coverUrl;
    final code = entry.language;
    final mark = _mark(context.carinaColors);
    return Padding(
      padding: const EdgeInsets.only(bottom: CarinaSpacing.sm),
      child: CarinaItemRow(
        title: entry.title,
        subtitle: entry.author,
        // The source's own note, on levels only: on an item row it repeats
        // what the row already shows.
        summary: entry.isNavigationEntry && !(opensItemPage ?? opensItem)(entry)
            ? entry.summary
            : null,
        isLinkOut: isLinkOut,
        linkOutHost: isLinkOut
            ? Uri.tryParse(entry.navigationLink!.href)?.host
            : null,
        kind: kind,
        fileType: fileType,
        // A catalog row is never a local copy, so a kind that streams shows
        // the live dot wherever the app declared one.
        kindSemanticLabel: kind?.displayName,
        cover: url == null ? null : CoverSource.network(url),
        imageCache: imageCache,
        categories: entry.subjectLabels,
        categoryActions: _subjectActions(),
        // The code the source published, named in the reader's own language.
        // One nothing can name comes back as itself rather than mislabeled.
        badgeLabel: code == null ? null : localizedLanguageName(context, code),
        // A row with a navigation link leads somewhere, whether or not it also
        // opens an item: it takes the chevron, and with no cover of its own it
        // takes the folder glyph. A catalog that publishes its files one level
        // down therefore draws folders for its books until it sends a
        // thumbnail, which is what the donor app drew too
        // (`lib/design_system/components/cards/entry_card_cover.dart` at
        // fablum's `3eb75a2e`, priority 3 ahead of the generated art).
        isNavigation: entry.isNavigationEntry,
        isDownloading: status.isAcquiring,
        downloadProgress: status.progress,
        downloadFailed: status.failed,
        onRetry: onRetry,
        onDismiss: onDismiss,
        onCancelDownload: status.canCancel ? onCancel : null,
        cancelSemanticLabel: cancelLabel,
        retryTooltip: retryTooltip,
        // A word on the affordance and a sentence in the ear are two
        // different jobs; an app with one string for both says so by sending
        // nothing for the second.
        retrySemanticLabel: retrySemanticLabel ?? retryTooltip,
        onTap: _tapHandler(),
        trailingWidget: mark == null
            ? null
            : Text(
                mark.$1,
                style: CarinaTypography.caption1.copyWith(color: mark.$2),
              ),
        // Drawn as words and announced as part of the row, so the one label
        // carries it instead of a second node after it.
        trailingSemanticLabel: mark?.$1,
      ),
    );
  }
}
