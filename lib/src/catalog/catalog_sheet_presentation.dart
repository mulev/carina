import 'package:flutter/material.dart';

import '../design_system/components/icon_button.dart';
import '../design_system/components/search_field.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_chrome.dart';
import 'catalog_title.dart';

/// The sheet host's title row and its trailing control.
abstract final class CatalogSheetPresentation {
  /// The sheet's title: the source's own name, at every depth.
  ///
  /// The back chevron it would otherwise carry is the trail's job, and the
  /// name stays above the field during a search — it is the only way into the
  /// switcher, and a search is not a reason to take it off the screen.
  static Widget title(BuildContext context, CatalogChrome chrome) {
    final name = CatalogTitle(
      name: chrome.title,
      onSwitchSource: _switch(chrome),
      anchorKey: chrome.anchorKey,
    );
    if (!chrome.isHeaderSearchActive) return name;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        name,
        CarinaSearchField.compact(
          hint: context.carinaL10n.catalogSearchHint,
          autofocus: true,
          onChanged: (_) {},
          onSubmitted: chrome.onSearchSubmitted,
        ),
      ],
    );
  }

  /// The search control, where this source can be searched from the header at
  /// all. The filter questions are pills in the list, not icons up here.
  static Widget? trailing(CatalogChrome chrome) {
    if (!chrome.canSearchFromHeader) return null;
    return CarinaIconButton(
      icon: chrome.isHeaderSearchActive ? Icons.close : Icons.search,
      onPressed: chrome.isHeaderSearchActive
          ? chrome.onClearSearch
          : chrome.onActivateSearch,
    );
  }

  static VoidCallback? _switch(CatalogChrome chrome) {
    final open = chrome.onSwitchSource;
    final key = chrome.anchorKey;
    if (open == null || key == null) return null;
    return () => open(key);
  }
}
