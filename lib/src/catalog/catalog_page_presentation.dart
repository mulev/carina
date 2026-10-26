import 'package:flutter/material.dart';

import '../design_system/components/app_bar.dart';
import '../design_system/components/icon_button.dart';
import '../design_system/components/search_field.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_chrome.dart';
import 'catalog_title.dart';

/// The page host's title, its search field and the control that opens one.
///
/// Where the reader is inside a source is the trail's to say, and what they
/// searched for is the status line's: this header carries the source's own
/// name at every depth, and nothing else.
abstract final class CatalogPagePresentation {
  /// The app bar for one frame of [chrome].
  static PreferredSizeWidget appBarFor(
    BuildContext context,
    CatalogChrome chrome,
  ) {
    final l10n = context.carinaL10n;
    if (chrome.isHeaderSearchActive) {
      return CarinaAppBar(
        automaticallyImplyLeading: false,
        leading: CarinaIconButton(
          icon: Icons.arrow_back,
          onPressed: chrome.onClearSearch,
          tooltip: l10n.catalogCancelSearch,
        ),
        titleWidget: CarinaSearchField.compact(
          hint: l10n.catalogSearchHint,
          autofocus: true,
          onChanged: (_) {},
          onSubmitted: chrome.onSearchSubmitted,
        ),
      );
    }

    return CarinaAppBar(
      titleWidget: CatalogTitle(
        name: chrome.title,
        onSwitchSource: _switch(chrome),
        anchorKey: chrome.anchorKey,
      ),
      actions: [
        // Only where the source published a search service: a field that
        // cannot search is worse than no field.
        if (chrome.feed != null && chrome.canSearchFromHeader)
          CarinaIconButton(
            icon: Icons.search,
            onPressed: chrome.onActivateSearch,
            tooltip: l10n.catalogSearchTooltip,
          ),
      ],
    );
  }

  /// The key and the callback are bound together here: the chrome carries the
  /// two facts, and the host that draws the name is where they meet.
  static VoidCallback? _switch(CatalogChrome chrome) {
    final open = chrome.onSwitchSource;
    final key = chrome.anchorKey;
    if (open == null || key == null) return null;
    return () => open(key);
  }
}
