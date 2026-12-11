import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../l10n/carina_l10n_context.dart';
import 'help_content.dart';
import 'help_navigation_row.dart';
import 'help_section_header.dart';

/// The help hub: the app's sections rendered as one scrollable list.
///
/// Usable outside [HelpSheet] — an app with room for a help page embeds this
/// directly, which is what a tablet layout wants.
class HelpHubView extends StatelessWidget {
  /// Renders [content]'s sections, opening the FAQ view through [onOpenFaq].
  const HelpHubView({
    required this.content,
    required this.onOpenFaq,
    super.key,
    this.scrollController,
  });

  /// Identifies the row a [HelpFaqRow] renders, for tests and for an app
  /// pointing a guidance lesson at it.
  static const faqRowKey = Key('help_row_faq');

  /// Sections and FAQ entries to render.
  final HelpContent content;

  /// Runs when the FAQ row is tapped.
  final VoidCallback onOpenFaq;

  /// Controller of the scroll view. A sheet passes its own so dragging the
  /// sheet and scrolling the list work together.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return SingleChildScrollView(
      controller: scrollController,
      padding: EdgeInsets.only(
        top: CarinaSpacing.sm,
        bottom: CarinaSpacing.sm + MediaQuery.of(context).padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, section) in content.sections.indexed) ...[
            if (index > 0) Divider(height: 1, color: colors.separator),
            if (section.title case final title?)
              HelpSectionHeader(title: title),
            for (final row in section.rows) _buildRow(context, row),
          ],
        ],
      ),
    );
  }

  // Exhaustive over the sealed HelpRow: a fourth row kind cannot compile
  // until the hub renders it.
  Widget _buildRow(BuildContext context, HelpRow row) => switch (row) {
    HelpActionRow(
      :final icon,
      :final label,
      :final onTap,
      :final showChevron,
    ) =>
      HelpNavigationRow(
        icon: icon,
        label: label,
        onTap: onTap,
        showChevron: showChevron,
      ),
    // A FAQ row with no entries behind it renders nothing rather than opening
    // an empty view — the same reasoning as the chevron rule.
    HelpFaqRow(:final icon, :final label) =>
      content.faq.isEmpty
          ? const SizedBox.shrink()
          : HelpNavigationRow(
              key: faqRowKey,
              icon: icon,
              label: label ?? context.carinaL10n.helpFaq,
              onTap: onOpenFaq,
            ),
    HelpCustomRow(:final child) => child,
  };
}
