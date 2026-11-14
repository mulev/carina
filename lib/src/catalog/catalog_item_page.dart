import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../collection/cards/item_row_cover.dart';
import '../design_system/components/button.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../images/remote_image_cache.dart';
import '../items/carina_item.dart';
import '../items/cover_source.dart';
import '../l10n/carina_l10n_context.dart';
import '../services/external_link_launcher.dart';
import 'catalog_acquisition_row.dart';
import 'catalog_crumb.dart';
import 'catalog_entry.dart';
import 'catalog_entry_row.dart';
import 'catalog_feed.dart';
import 'catalog_item_description.dart';
import 'catalog_item_section.dart';
import 'catalog_link.dart';
import 'catalog_ways_out_section.dart';
import 'catalog_website_row.dart';
import 'owned_items.dart';

/// Which of an entry's acquisition links the page's own button would take.
///
/// Carina has no preference of its own: with no function at all the page takes
/// the first link the source listed, and an app with a format order says so by
/// passing its own. Returning null is that app saying it can take none of
/// them — the page then says so rather than offering a button that would lie.
typedef CatalogPreferredLink = CatalogLink? Function(List<CatalogLink> links);

/// Which of an entry's acquisition links this app can take at all, in the
/// order it shows them.
///
/// With no function the page lists every acquisition link the source
/// published, which is right for an app that can open anything. An app with a
/// format table says so here, and the files it cannot open are not offered as
/// taps that would start something it cannot finish.
typedef CatalogAcquirableLinks =
    List<CatalogLink> Function(List<CatalogLink> links);

/// One entry, as the page the source's own response already describes: its
/// cover, its author, the file the app would take and what it weighs, one
/// button, the source's description, and the other files.
///
/// Same layout and same order whichever source answered: a source supplies
/// facts, never structure. A section with nothing in it is not drawn — a
/// source that gives less does not make the page sag.
class CatalogItemPage extends StatelessWidget {
  /// Draws [entry] as a page.
  const CatalogItemPage({
    required this.entry,
    required this.feed,
    required this.sourceName,
    required this.labelOf,
    required this.acquireLabel,
    required this.openLabel,
    required this.onAcquire,
    required this.onOpenOwned,
    required this.onNavigate,
    super.key,
    this.ownedItems,
    this.status = const CatalogAcquisitionStatus(),
    this.kindOf,
    this.acquirableLinks,
    this.preferredLink,
    this.imageCache,
    this.scrollController,
    this.launch = launchUrl,
  });

  /// The source's own entry for this item, detail responses already unioned
  /// in.
  final CatalogEntry entry;

  /// The response [entry] was read out of, for the links the source put at
  /// response level: the ways out and the page it published for this item.
  final CatalogFeed feed;

  /// The source's own name, for the one line shown when nothing here opens.
  final String sourceName;

  /// The app's word for an acquisition link's media type.
  final CatalogLinkLabel labelOf;

  /// The app's kind for an acquisition link.
  final CatalogLinkKind? kindOf;

  /// Which link the primary button takes. No function takes the first link the
  /// source listed; a function that returns null says this app can take none
  /// of the ones the source published.
  final CatalogPreferredLink? preferredLink;

  /// Which of the source's acquisition links this app can take. No function
  /// lists every one the source published.
  final CatalogAcquirableLinks? acquirableLinks;

  /// What the primary button says while the item is not held, in the app's
  /// words.
  final String acquireLabel;

  /// What it says once the collection holds the item.
  final String openLabel;

  /// Which rows the collection already holds. The page agrees with the list it
  /// was opened from: an item already held offers [openLabel], never an
  /// acquire that would take a second copy.
  final OwnedItems? ownedItems;

  /// This item's acquisition, right now.
  final CatalogAcquisitionStatus status;

  /// Starts an acquire for the link — the chosen file, or one of the others.
  final void Function(CatalogLink link) onAcquire;

  /// Opens the copy the collection already holds.
  final void Function(CarinaItem item) onOpenOwned;

  /// Walks the catalog into a way out.
  final void Function(CatalogCrumb crumb) onNavigate;

  /// Where a remote cover's bytes are read through.
  final RemoteImageCache? imageCache;

  /// The host's own controller — a sheet's drag controller, or a pane's.
  final ScrollController? scrollController;

  /// Overrides the platform launcher in tests.
  final ExternalUrlLaunch launch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    final published = entry.acquisitionLinks;
    // The files this app can take, in its own order. Everything below — the
    // one the button takes, the ones under "other formats" — comes out of
    // this list, so a tap can never start something the app cannot finish.
    final links = acquirableLinks?.call(published) ?? published;
    final chosen = preferredLink == null
        ? (links.isEmpty ? null : links.first)
        : preferredLink!(links);
    final others = [
      for (final link in links)
        if (!identical(link, chosen)) link,
    ];
    final hasDescription =
        entry.descriptionMarkup != null || entry.summary != null;
    // Both descriptions drop a paragraph that only repeats a link, so both
    // need the source's own link titles.
    final linkTitles = {for (final link in entry.links) ?link.title};

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: CarinaSpacing.lg,
        vertical: CarinaSpacing.md,
      ),
      children: [
        _header(context, chosen),
        const SizedBox(height: CarinaSpacing.lg),
        if (ownedItems == null)
          _action(context, chosen)
        else
          ListenableBuilder(
            listenable: ownedItems!,
            builder: (context, _) => _action(context, chosen),
          ),
        if (hasDescription) ...[
          const SizedBox(height: CarinaSpacing.lg),
          CatalogItemDescription(
            markup: entry.descriptionMarkup,
            text: entry.summary,
            linkTitles: linkTitles,
            launch: launch,
          ),
        ],
        // What the source filed around its summary: one tap away, never on the
        // page, and never a second copy of the summary.
        if (entry.descriptionDetailsMarkup != null) ...[
          const SizedBox(height: CarinaSpacing.md),
          CatalogItemSection(
            title: l10n.catalogMoreInformation,
            children: [
              CatalogItemDescription(
                markup: entry.descriptionDetailsMarkup,
                linkTitles: linkTitles,
                launch: launch,
              ),
            ],
          ),
        ],
        if (others.isNotEmpty) ...[
          const SizedBox(height: CarinaSpacing.md),
          CatalogItemSection(
            title: l10n.catalogOtherFormats,
            count: others.length,
            children: [
              for (final link in others)
                CatalogAcquisitionRow(
                  link: link,
                  labelOf: labelOf,
                  kindOf: kindOf,
                  onTap: () => onAcquire(link),
                ),
            ],
          ),
        ],
        // The ways out are where the item ends, not where it is interrupted,
        // and nothing at all when the source published none.
        CatalogWaysOutSection(
          waysOut: feed.waysOut,
          onOpen: (link) =>
              onNavigate(CatalogCrumb(url: link.href, title: link.title!)),
        ),
        // Last on the page: the source's own page for this item, which is the
        // only address its terms ask a credit to point at.
        CatalogWebsiteRow(
          sourceName: sourceName,
          url: feed.landingPage,
          launch: launch,
        ),
      ],
    );
  }

  Widget _header(BuildContext context, CatalogLink? chosen) {
    final url = entry.coverUrl;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: ItemRowCover(
            title: entry.title,
            cover: url == null ? null : CoverSource.network(url),
            imageCache: imageCache,
            width: ItemRowCover.defaultWidth * _coverScale,
            height: ItemRowCover.defaultHeight * _coverScale,
          ),
        ),
        const SizedBox(width: CarinaSpacing.lg),
        Expanded(
          // One node: the title, the author and the file this page would take
          // are one thing a screen reader should hear in one breath, not
          // three stops. The button below carries its own label and action.
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: CarinaTypography.title3.copyWith(
                    color: context.carinaColors.label,
                  ),
                ),
                if (entry.author != null) ...[
                  const SizedBox(height: CarinaSpacing.xs),
                  // Text, not a link: an author link is one of the ways out.
                  Text(
                    entry.author!,
                    style: CarinaTypography.subheadline.copyWith(
                      color: context.carinaColors.secondaryLabel,
                    ),
                  ),
                ],
                // The file this page would take, beside the cover and under
                // the author. The button that takes it is full width below the
                // whole block.
                if (chosen != null) ...[
                  const SizedBox(height: CarinaSpacing.sm),
                  CatalogAcquisitionRow(
                    link: chosen,
                    labelOf: labelOf,
                    kindOf: kindOf,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// How much larger the page's cover is than a row's.
  ///
  /// Twice the collection row's own slot rather than a number of its own: the
  /// catalog declares no size the design system has not already named.
  static const double _coverScale = 2;

  /// The file the app would take, and the one button that takes it — or, while
  /// that acquisition runs, how far it has got.
  Widget _action(BuildContext context, CatalogLink? chosen) {
    if (status.isAcquiring) {
      return LinearProgressIndicator(value: status.progress);
    }
    if (chosen == null) return _nothingToAcquire(context);
    final owned = ownedItems?.matchOf(entry)?.item;
    // Full width, under the whole header. The file it takes is named beside
    // the cover: a row holding both gives the button its intrinsic width first
    // and leaves the file whatever is over — nothing at all, in any language
    // whose word for the action is longer than English's.
    return CarinaButton.primary(
      label: owned == null ? acquireLabel : openLabel,
      onPressed: () => owned == null ? onAcquire(chosen) : onOpenOwned(owned),
    );
  }

  /// What a source with nothing this app can take gets: no button that would
  /// lie, and the sentence for the case it actually is.
  ///
  /// Two cases, never one line for both. A source that published no file at
  /// all gets a sentence naming no format, because there is none to name. A
  /// source whose files are all in a format this app cannot open gets its own
  /// name and that format, which is the only thing that tells the reader why a
  /// page with files on it offers nothing to take. The format named is the
  /// source's own label where it published a label-shaped one and the app's
  /// word where it did not, the same [catalogLinkLabel] rule the acquisition
  /// rows follow.
  Widget _nothingToAcquire(BuildContext context) {
    final l10n = context.carinaL10n;
    final published = entry.acquisitionLinks;
    return Text(
      published.isEmpty
          ? l10n.catalogNothingToAcquire
          : l10n.catalogOnlyUnsupportedFormat(
              sourceName,
              catalogLinkLabel(published.first, labelOf),
            ),
      style: CarinaTypography.body.copyWith(
        color: context.carinaColors.secondaryLabel,
      ),
    );
  }
}
