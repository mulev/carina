import 'package:flutter/material.dart';

import '../../l10n/carina_localizations.dart';
import '../design_system/components/chip.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import '../l10n/language_display.dart';
import 'catalog_entry.dart';
import 'catalog_entry_grouping.dart';

/// The chip label for [axis], which is also what the status line says the rows
/// were grouped by — one word, so the line and the filled chip can never
/// disagree.
String catalogGroupAxisLabel(CarinaLocalizations l10n, CatalogGroupAxis axis) =>
    switch (axis) {
      CatalogGroupAxis.subject => l10n.catalogAxisSubject,
      CatalogGroupAxis.author => l10n.catalogAxisAuthor,
      CatalogGroupAxis.language => l10n.catalogAxisLanguage,
    };

/// The list a flat level gets: the axis chips, then a heading and its rows for
/// every group the app made.
///
/// One `ListView` over one flattened row list, so there is one scrollable and
/// one next-page trigger, exactly as the flat list has.
class CatalogGroupedEntryList extends StatelessWidget {
  /// Draws [groups], grouped by [axis].
  const CatalogGroupedEntryList({
    required this.groups,
    required this.axis,
    required this.offeredAxes,
    required this.onAxisSelected,
    required this.buildRow,
    required this.padding,
    super.key,
    this.scrollController,
    this.onLoadMore,
    this.isLoadingNextPage = false,
  });

  /// The groups, in the order the grouping produced them.
  final List<CatalogEntryGroup> groups;

  /// What they were grouped by.
  final CatalogGroupAxis axis;

  /// The axes this list could be grouped by instead.
  final List<CatalogGroupAxis> offeredAxes;

  /// Regroups by the axis whose chip was tapped.
  final ValueChanged<CatalogGroupAxis> onAxisSelected;

  /// One row as the widget the list draws.
  final Widget Function(CatalogEntry entry) buildRow;

  /// What the list insets its rows by.
  final EdgeInsets padding;

  /// The surface's own scroll controller.
  final ScrollController? scrollController;

  /// Called when the last row builds. Null on a level that advertises no next
  /// page, and on a screen that does not page.
  final VoidCallback? onLoadMore;

  /// Draws the footer spinner while the next page is in flight.
  final bool isLoadingNextPage;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget Function(BuildContext)>[
      _chips,
      for (final group in groups) ...[
        (context) => _heading(context, group),
        for (final entry in group.entries) (_) => buildRow(entry),
      ],
      if (isLoadingNextPage)
        (_) => const Padding(
          padding: EdgeInsets.all(CarinaSpacing.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
    ];
    // Reaching the last row is the request for the next page, and that row
    // only builds when it scrolls into view.
    final lastRow = rows.length - (isLoadingNextPage ? 2 : 1);

    return ListView.builder(
      controller: scrollController,
      // Not `primary` once it has a controller, and the pull-to-refresh above
      // it needs an overscroll even when the groups are shorter than the
      // window.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      itemCount: rows.length,
      itemBuilder: (context, index) {
        if (index == lastRow && onLoadMore != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore!());
        }
        return rows[index](context);
      },
    );
  }

  Widget _chips(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.sm),
    child: Wrap(
      spacing: CarinaSpacing.xs,
      runSpacing: CarinaSpacing.xs,
      children: [for (final offered in offeredAxes) _chip(context, offered)],
    ),
  );

  Widget _chip(BuildContext context, CatalogGroupAxis chipAxis) {
    final label = catalogGroupAxisLabel(context.carinaL10n, chipAxis);
    final isSelected = chipAxis == axis;
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: () => onAxisSelected(chipAxis),
        borderRadius: CarinaRadii.xlAll,
        child: ExcludeSemantics(
          child: CarinaChip(
            label: label,
            variant: isSelected
                ? CarinaChipVariant.tintedPrimary
                : CarinaChipVariant.neutral,
          ),
        ),
      ),
    );
  }

  Widget _heading(BuildContext context, CatalogEntryGroup group) {
    final label = group.key == null
        ? context.carinaL10n.catalogGroupEverythingElse
        : _groupLabel(context, group.key!);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          CarinaSpacing.sm,
          CarinaSpacing.lg,
          CarinaSpacing.sm,
          CarinaSpacing.sm,
        ),
        child: Text(
          '$label · ${group.entries.length}',
          style: CarinaTypography.footnote.copyWith(
            color: context.carinaColors.secondaryLabel,
          ),
        ),
      ),
    );
  }

  /// A subject and an author are the source's own words, rendered verbatim. A
  /// language key is a code rather than a word, so it is resolved in the
  /// reader's own language and falls back to the code itself.
  String _groupLabel(BuildContext context, String key) =>
      axis == CatalogGroupAxis.language
      ? localizedLanguageName(context, key)
      : key;
}
