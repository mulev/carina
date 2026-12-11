import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/typography.dart';
import 'icon_button.dart';
import 'search_field.dart';

/// App bar mode for internal use.
enum _CarinaAppBarMode { standard, search, action }

/// Design system app bar component.
///
/// Provides three modes:
/// - Standard: title with optional subtitle and actions
/// - Search: integrated search field with toggle
/// - Action: special action mode (delete/edit)
///
/// The search mode's own chrome — the field placeholder and the toggle
/// tooltips — comes from [MaterialLocalizations], with [searchHint],
/// [searchTooltip] and [closeSearchTooltip] as the caller's override seam.
class CarinaAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Standard app bar with title and optional actions.
  const CarinaAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.leading,
    this.leadingWidth,
    this.actions,
    this.automaticallyImplyLeading = true,
    this.centerTitle,
  }) : _mode = _CarinaAppBarMode.standard,
       onSearchChanged = null,
       onSearchToggle = null,
       isSearchActive = false,
       searchQuery = null,
       searchHint = null,
       closeSearchTooltip = null,
       searchTooltip = null,
       searchButtonKey = null,
       leadingAction = null,
       trailingAction = null,
       centerWidget = null;

  /// App bar with integrated search functionality.
  const CarinaAppBar.withSearch({
    required this.onSearchChanged,
    required this.onSearchToggle,
    required this.isSearchActive,
    super.key,
    this.searchQuery,
    this.searchHint,
    this.closeSearchTooltip,
    this.searchTooltip,
    this.searchButtonKey,
    this.title,
    this.actions,
  }) : _mode = _CarinaAppBarMode.search,
       titleWidget = null,
       subtitle = null,
       leading = null,
       leadingWidth = null,
       automaticallyImplyLeading = false,
       centerTitle = null,
       leadingAction = null,
       trailingAction = null,
       centerWidget = null;

  /// Action mode app bar (delete mode, edit mode).
  const CarinaAppBar.action({
    required this.leadingAction,
    required this.trailingAction,
    super.key,
    this.centerWidget,
  }) : _mode = _CarinaAppBarMode.action,
       title = null,
       titleWidget = null,
       subtitle = null,
       leading = null,
       leadingWidth = null,
       actions = null,
       automaticallyImplyLeading = false,
       centerTitle = null,
       onSearchChanged = null,
       onSearchToggle = null,
       isSearchActive = false,
       searchQuery = null,
       searchHint = null,
       closeSearchTooltip = null,
       searchTooltip = null,
       searchButtonKey = null;

  final _CarinaAppBarMode _mode;

  /// Title line, in headline type. Already localized.
  final String? title;

  /// Custom widget rendered in the title area, in preference to [title] and
  /// [subtitle].
  final Widget? titleWidget;

  /// Second line below [title], in footnote type. Already localized.
  final String? subtitle;

  /// Widget shown before the title.
  final Widget? leading;

  /// Width reserved for [leading].
  final double? leadingWidth;

  /// Widgets shown at the trailing end of the bar.
  final List<Widget>? actions;

  /// Whether the bar draws a back button when [leading] is null.
  final bool automaticallyImplyLeading;

  /// Whether the title is centred.
  final bool? centerTitle;

  /// Called on every edit of the search field.
  final ValueChanged<String>? onSearchChanged;

  /// Called when the search toggle is tapped.
  final VoidCallback? onSearchToggle;

  /// Whether the search field replaces the title.
  final bool isSearchActive;

  /// Current query, for callers that restore a search across rebuilds.
  final String? searchQuery;

  /// Placeholder for the search field. Defaults to the platform's localized
  /// search label.
  final String? searchHint;

  /// Tooltip for the toggle while search is active. Defaults to the platform's
  /// localized close tooltip.
  final String? closeSearchTooltip;

  /// Tooltip for the toggle while search is closed. Defaults to the platform's
  /// localized search label, which is not every app's own word for it.
  final String? searchTooltip;

  /// Key applied to the search toggle, so a guidance spotlight anchors that
  /// one button rather than the whole bar.
  final GlobalKey? searchButtonKey;

  /// Leading slot of the action mode.
  final Widget? leadingAction;

  /// Trailing slot of the action mode.
  final Widget? trailingAction;

  /// Optional centre slot of the action mode.
  final Widget? centerWidget;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => switch (_mode) {
    _CarinaAppBarMode.standard => _buildStandard(context),
    _CarinaAppBarMode.search => _buildSearch(context),
    _CarinaAppBarMode.action => _buildAction(context),
  };

  Widget _buildStandard(BuildContext context) {
    final colors = context.carinaColors;
    Widget? titleContent;

    if (titleWidget != null) {
      titleContent = titleWidget;
    } else if (title != null) {
      if (subtitle != null) {
        titleContent = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centerTitle == true
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              title!,
              style: CarinaTypography.headline.copyWith(color: colors.label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle!,
              style: CarinaTypography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        );
      } else {
        titleContent = Text(
          title!,
          style: CarinaTypography.headline.copyWith(color: colors.label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
    }

    return AppBar(
      backgroundColor: colors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: automaticallyImplyLeading,
      leading: leading,
      leadingWidth: leadingWidth,
      title: titleContent,
      centerTitle: centerTitle,
      actions: actions,
      iconTheme: IconThemeData(color: colors.primary),
    );
  }

  Widget _buildSearch(BuildContext context) {
    final colors = context.carinaColors;
    final strings = MaterialLocalizations.of(context);
    return AppBar(
      backgroundColor: colors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          // Spacer when search not active to push icons to right
          if (!isSearchActive) const Spacer(),

          // Expanded search field when active
          if (isSearchActive)
            Expanded(
              child: CarinaSearchField.compact(
                onChanged: onSearchChanged!,
                hint: searchHint,
                autofocus: true,
              ),
            ),

          // Search/Close toggle button
          CarinaIconButton(
            key: searchButtonKey,
            icon: isSearchActive ? Icons.close : Icons.search,
            onPressed: onSearchToggle,
            tooltip: isSearchActive
                ? (closeSearchTooltip ?? strings.closeButtonTooltip)
                : (searchTooltip ?? strings.searchFieldLabel),
          ),

          // Additional actions
          ...?actions,
        ],
      ),
      iconTheme: IconThemeData(color: colors.primary),
    );
  }

  Widget _buildAction(BuildContext context) {
    final colors = context.carinaColors;
    return AppBar(
      backgroundColor: colors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [leadingAction!, ?centerWidget, trailingAction!],
      ),
    );
  }
}
