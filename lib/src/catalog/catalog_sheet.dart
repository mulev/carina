import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../design_system/components/bottom_sheet.dart';
import 'catalog_browse_spec.dart';
import 'catalog_chrome.dart';
import 'catalog_sheet_presentation.dart';
import 'catalog_view.dart';

/// Bottom-sheet host for a browsing session.
///
/// Owns the sheet chrome — title row, trailing control and the platform back
/// gesture — and nothing else.
class CatalogSheet extends StatelessWidget {
  /// Mounts [spec] inside sheet chrome.
  const CatalogSheet({
    required this.spec,
    required this.scrollController,
    super.key,
    this.onSwitchSource,
    this.anchorKey,
  });

  /// What this session browses.
  final CatalogBrowseSpec spec;

  /// The sheet's own drag controller, so dragging the sheet and scrolling the
  /// list work together.
  final ScrollController scrollController;

  /// Opens the list of saved sources, handed the key it hangs from.
  final void Function(GlobalKey anchorKey)? onSwitchSource;

  /// The key this host wants on the source's name, so a one-time note can
  /// point at it. Null leaves the name with a key of carina's own.
  final GlobalKey? anchorKey;

  /// Raises a browsing session as a modal sheet.
  static Future<void> show({
    required BuildContext context,
    required CatalogBrowseSpec spec,
    void Function(GlobalKey anchorKey)? onSwitchSource,
  }) => CarinaBottomSheet.show<void>(
    context: context,
    builder: (scrollController) => CatalogSheet(
      spec: spec,
      scrollController: scrollController,
      onSwitchSource: onSwitchSource,
    ),
  );

  @override
  Widget build(BuildContext context) => CatalogView(
    spec: spec,
    scrollController: scrollController,
    onSwitchSource: onSwitchSource,
    anchorKey: anchorKey,
    chrome: _frame,
  );

  Widget _frame(BuildContext context, CatalogChrome chrome, Widget body) {
    final walksBack = defaultTargetPlatform == TargetPlatform.android;
    return PopScope(
      // On iOS a swipe-down always dismisses, and the trail is the in-sheet
      // way back to the front page. On Android a hardware back walks one
      // crumb and then leaves the sheet.
      canPop: !walksBack || chrome.stackDepth <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && walksBack) chrome.onNavigateBack();
      },
      child: CarinaBottomSheet(
        titleWidget: CatalogSheetPresentation.title(context, chrome),
        trailing: CatalogSheetPresentation.trailing(chrome),
        content: body,
      ),
    );
  }
}
