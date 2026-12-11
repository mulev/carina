import 'package:flutter/material.dart';

import '../design_system/components/search_field.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'help_content.dart';
import 'help_faq_search.dart';
import 'help_section_header.dart';

/// The app's FAQ entries, grouped by category and filtered by a search field.
///
/// Usable outside [HelpSheet], and wrappable: an app whose answer quotes a
/// number that can move — a free-tier cap, say — rebuilds this view from its
/// own `ListenableBuilder` with a fresh entry list. Carina holds no such state
/// of its own.
class HelpFaqView extends StatefulWidget {
  /// Renders [entries], newest grouping rules applied on every keystroke.
  const HelpFaqView({required this.entries, super.key, this.scrollController});

  /// Identifies the search field, for tests and for an app pointing a
  /// guidance lesson at it.
  static const searchFieldKey = Key('help_faq_search');

  /// Questions to render. Order decides group order.
  final List<HelpFaqEntry> entries;

  /// Controller of the list. A sheet passes its own so dragging the sheet and
  /// scrolling the list work together.
  final ScrollController? scrollController;

  @override
  State<HelpFaqView> createState() => _HelpFaqViewState();
}

class _HelpFaqViewState extends State<HelpFaqView> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.carinaL10n;
    final colors = context.carinaColors;
    final groups = groupFaqEntries(widget.entries, query: _query);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: CarinaSpacing.lg,
            vertical: CarinaSpacing.sm,
          ),
          child: CarinaSearchField.compact(
            key: HelpFaqView.searchFieldKey,
            onChanged: (value) => setState(() => _query = value),
            hint: l10n.helpFaqSearchHint,
          ),
        ),
        Divider(height: 1, color: colors.separator),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Text(
                    l10n.helpFaqNoResults,
                    style: CarinaTypography.body.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                )
              : ListView.builder(
                  controller: widget.scrollController,
                  itemCount: groups.length,
                  itemBuilder: (context, index) =>
                      _FaqGroup(group: groups[index]),
                ),
        ),
      ],
    );
  }
}

class _FaqGroup extends StatelessWidget {
  const _FaqGroup({required this.group});

  final HelpFaqGroup group;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (group.title case final title?) HelpSectionHeader(title: title),
        for (final entry in group.entries)
          ExpansionTile(
            title: Text(entry.question, style: CarinaTypography.body),
            tilePadding: const EdgeInsets.symmetric(
              horizontal: CarinaSpacing.lg,
              vertical: CarinaSpacing.xs,
            ),
            childrenPadding: const EdgeInsets.only(
              left: CarinaSpacing.lg,
              right: CarinaSpacing.lg,
              bottom: CarinaSpacing.md,
            ),
            iconColor: colors.secondaryLabel,
            collapsedIconColor: colors.tertiaryLabel,
            children: [
              // No alignment wrapper: `ExpansionTile` centres its children,
              // which is what an answer short enough to fit one line did in
              // the app this view came from. A wrapper here would left-align
              // that one case and nothing else.
              Text(
                entry.answer,
                style: CarinaTypography.subheadline.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
              if (entry.link case final link?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: link.onFollow,
                    child: Text(link.label),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
