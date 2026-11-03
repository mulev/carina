import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

/// Design system bottom sheet component.
///
/// Provides consistent bottom sheet chrome: handle bar, header row (title +
/// optional trailing widget), a scrollable content area, and an optional
/// sticky footer above the safe-area padding.
///
/// Use [CarinaBottomSheet.show] to present a sheet with adaptive height via
/// [DraggableScrollableSheet] (starts at 60%, draggable up to 85%, never
/// full-screen on any device size).
///
/// Usage:
/// ```dart
/// CarinaBottomSheet.show(
///   context: context,
///   builder: (scrollController) => CarinaBottomSheet(
///     title: 'My Sheet',
///     content: ListView.builder(controller: scrollController, ...),
///     trailing: TextButton(onPressed: ..., child: Text('Done')),
///   ),
/// );
/// ```
class CarinaBottomSheet extends StatelessWidget {
  /// Creates sheet chrome around [content].
  const CarinaBottomSheet({
    required this.content,
    super.key,
    this.title = '',
    this.titleWidget,
    this.trailing,
    this.footer,
  }) : assert(
         title != '' || titleWidget != null,
         'Provide either title or titleWidget',
       );

  /// Title shown in the sheet header. Optional when [titleWidget] is provided.
  final String title;

  /// Custom widget rendered in the title area of the header row. When provided,
  /// overrides [title]. Useful for placing a [TextField] or composite widget
  /// (e.g., back button + title) in the header.
  final Widget? titleWidget;

  /// Scrollable body of the sheet. Wire up any internal [ListView] or
  /// [CustomScrollView] to the [ScrollController] provided by [show]'s builder.
  final Widget content;

  /// Optional widget placed at the trailing end of the header row (e.g., a
  /// "Done" text button).
  final Widget? trailing;

  /// Optional widget pinned below the scrollable content and above the
  /// safe-area padding (e.g., a destructive action row).
  final Widget? footer;

  /// Presents a bottom sheet with [DraggableScrollableSheet] sizing.
  ///
  /// [builder] receives a [ScrollController] that must be passed to the
  /// scrollable widget inside the sheet so dragging the sheet and scrolling
  /// the list work together correctly.
  ///
  /// [initialChildSize], [minChildSize], and [maxChildSize] are fractions of
  /// screen height. Defaults (0.6 / 0.4 / 0.85) suit most selection sheets.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget Function(ScrollController scrollController) builder,
    double initialChildSize = 0.6,
    double minChildSize = 0.4,
    double maxChildSize = 0.85,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      initialChildSize: initialChildSize,
      minChildSize: minChildSize,
      maxChildSize: maxChildSize,
      expand: false,
      builder: (_, scrollController) => builder(scrollController),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;

    return Material(
      color: colors.background,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(borderRadius: CarinaRadii.mdTop),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.symmetric(vertical: CarinaSpacing.xs),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colors.tertiaryLabel,
                borderRadius: CarinaRadii.xsAll,
              ),
            ),
            // Header row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CarinaSpacing.lg,
                vertical: CarinaSpacing.xs,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: CarinaSpacing.minTouchTarget,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child:
                          titleWidget ??
                          Text(
                            title,
                            style: CarinaTypography.headline.copyWith(
                              color: colors.label,
                            ),
                          ),
                    ),
                    ?trailing,
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colors.separator),
            // Scrollable content
            Expanded(child: content),
            // Optional sticky footer
            if (footer != null) ...[
              Divider(height: 1, color: colors.separator),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
