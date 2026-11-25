import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/icon_button.dart';
import '../design_system/components/loading_indicator.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/shadows.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';

/// One saved source, as the app keeps it.
///
/// Carina stores nothing and seeds nothing: the rows arrive as values, and
/// what a tap or a removal means is the app's.
@immutable
class CatalogSourceRecord {
  /// Declares a saved source.
  const CatalogSourceRecord({
    required this.id,
    required this.title,
    required this.address,
    this.isSelected = false,
    this.isRemovable = true,
    this.isReachable,
  });

  /// The app's own identity for this record.
  final String id;

  /// The source's name, as the app saved it.
  final String title;

  /// Its front-page address.
  final String address;

  /// Whether this is the source on screen behind the switcher.
  final bool isSelected;

  /// Whether this row offers a removal control. An app's fallback source sets
  /// this false, so the list can never be emptied under the reader.
  final bool isRemovable;

  /// Whether the app's last probe found it answering. Null while that is still
  /// unknown, which draws the row with a spinner rather than a verdict.
  final bool? isReachable;
}

/// Every saved source, with its tick and its removal.
///
/// Two containers present these rows — sheet chrome on a narrow window, an
/// anchored menu on a wide one — so the list closes nothing itself. It reports
/// the row through [onChosen]; only the container knows whether that means
/// popping a route or removing an overlay entry.
class CatalogSwitcherList extends StatelessWidget {
  /// Draws [records] in the order the app ordered them.
  const CatalogSwitcherList({
    required this.records,
    required this.onChosen,
    super.key,
    this.onRemove,
    this.removeTooltip,
    this.scrollController,
  });

  /// The saved sources, in the app's own order, as the app keeps them now.
  ///
  /// A list rather than a snapshot: a reachability verdict that lands while
  /// this list is open belongs on its row, and a source the app removed
  /// leaves the list rather than staying on it and still opening.
  final ValueListenable<List<CatalogSourceRecord>> records;

  /// Called with the row the reader picked.
  final ValueChanged<CatalogSourceRecord> onChosen;

  /// Called with the row whose removal control was tapped. Whether to confirm,
  /// and what removal means, is the app's. Null draws no removal control at
  /// all.
  final ValueChanged<CatalogSourceRecord>? onRemove;

  /// The removal control's own word, in the app's vocabulary. Null uses
  /// carina's, which names a source rather than whatever the app calls one.
  final String? removeTooltip;

  /// Null in the anchored menu, where the list owns its own scrolling.
  final ScrollController? scrollController;

  /// The host as a person would write it — `192.168.1.50:8080`.
  static String hostLabel(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return url;
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: records,
    builder: (context, rows, _) => ListView.builder(
      controller: scrollController,
      // The menu's card sizes to its rows; a sheet hands the list a height of
      // its own.
      shrinkWrap: scrollController == null,
      padding: EdgeInsets.fromLTRB(
        CarinaSpacing.sm,
        CarinaSpacing.sm,
        CarinaSpacing.sm,
        CarinaSpacing.sm + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: rows.length,
      itemBuilder: (context, index) => _row(context, rows[index]),
    ),
  );

  Widget _row(BuildContext context, CatalogSourceRecord record) {
    final l10n = context.carinaL10n;
    final colors = context.carinaColors;
    final checking = record.isReachable == null;
    final unreachable = record.isReachable == false;
    final host = hostLabel(record.address);
    final remove = onRemove;

    final card = Container(
      margin: const EdgeInsets.only(bottom: CarinaSpacing.sm),
      decoration: BoxDecoration(
        color: colors.secondaryBackground,
        borderRadius: CarinaRadii.mdAll,
        boxShadow: context.carinaShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // A dimmed row is still a row: reachability is one probe, one moment
          // ago, and refusing the tap turns a source that was busy for a
          // second into one nothing can ever open again.
          onTap: () => onChosen(record),
          borderRadius: CarinaRadii.mdAll,
          child: ListTile(
            leading: const Icon(Icons.rss_feed),
            title: Text(record.title),
            subtitle: Text(
              unreachable ? l10n.catalogRowNotAnswering(host) : host,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: unreachable
                  ? CarinaTypography.caption2.copyWith(
                      color: colors.destructive,
                    )
                  : null,
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (checking) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CarinaLoadingIndicator(),
                  ),
                  const SizedBox(width: CarinaSpacing.xs),
                ],
                if (record.isSelected) const Icon(Icons.check),
                if (remove != null && record.isRemovable)
                  CarinaIconButton(
                    // Without it the control is a tap target with no label —
                    // the one thing a labelled-target guideline is for.
                    tooltip: removeTooltip ?? l10n.catalogRemoveSource,
                    icon: Icons.delete_outline,
                    // The destructive glyph is neutral: primary is this app's
                    // affirmative colour, and the confirmation this opens is
                    // what wears `colors.destructive`.
                    color: colors.label,
                    onPressed: () => remove(record),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    final row = Semantics(selected: record.isSelected, child: card);
    return unreachable ? Opacity(opacity: 0.5, child: row) : row;
  }
}
