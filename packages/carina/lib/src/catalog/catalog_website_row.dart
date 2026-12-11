import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import '../services/external_link_launcher.dart';

/// The credit a source's terms of use ask for, at the end of an item's page:
/// the source's own name, opening the page that source published for the item.
///
/// Nothing here is assembled. The address arrives as the source wrote it, and
/// an item the source gave no page for draws no row — which is also why no
/// host is named in this file.
class CatalogWebsiteRow extends StatelessWidget {
  /// Draws the credit row for [sourceName] at [url].
  const CatalogWebsiteRow({
    required this.sourceName,
    required this.url,
    super.key,
    this.launch = launchUrl,
  });

  /// The source's own name, as it was saved. Drawn verbatim inside the
  /// sentence, never translated.
  final String sourceName;

  /// The page the source published for this item. Null is the ordinary case
  /// for a source that publishes none, and takes the row off the screen rather
  /// than inventing an address for it.
  final String? url;

  /// Overrides the platform launcher in tests.
  final ExternalUrlLaunch launch;

  @override
  Widget build(BuildContext context) {
    final page = url;
    if (page == null) return const SizedBox.shrink();

    final colors = context.carinaColors;
    final label = context.carinaL10n.catalogVisitWebsite(sourceName);
    void open() => launchExternalWebUrl(page, launch: launch);
    // The role carries the label and the action, and the subtree is dropped:
    // the same shape the ways out use, where without `excludeSemantics` the
    // activate gesture does nothing.
    return Semantics(
      button: true,
      label: label,
      onTap: open,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: CarinaSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CarinaSpacing.md,
                vertical: CarinaSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: CarinaTypography.body.copyWith(
                        color: colors.secondaryLabel,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.open_in_new,
                    size: 20,
                    color: colors.tertiaryLabel,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
