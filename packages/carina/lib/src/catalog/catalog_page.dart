import 'package:flutter/material.dart';

import 'catalog_browse_spec.dart';
import 'catalog_page_presentation.dart';
import 'catalog_view.dart';

/// Full-window host for a browsing session.
///
/// Owns the app bar and nothing else: the trail, search, acquisition and
/// paging all live in [CatalogView]. It takes no scroll controller — a page
/// owns no drag handle, which is why the session's is nullable.
class CatalogPage extends StatelessWidget {
  /// Mounts [spec] as a route.
  const CatalogPage({
    required this.spec,
    super.key,
    this.onSwitchSource,
    this.anchorKey,
  });

  /// What this session browses.
  final CatalogBrowseSpec spec;

  /// Opens the list of saved sources, handed the key it hangs from. Null takes
  /// the chevron off — a host that cannot switch sources shows no affordance
  /// for it.
  final void Function(GlobalKey anchorKey)? onSwitchSource;

  /// The key this host wants on the source's name, so a one-time note can
  /// point at it. Null leaves the name with a key of carina's own.
  final GlobalKey? anchorKey;

  @override
  Widget build(BuildContext context) => CatalogView(
    spec: spec,
    onSwitchSource: onSwitchSource,
    anchorKey: anchorKey,
    chrome: (context, chrome, body) => Scaffold(
      appBar: CatalogPagePresentation.appBarFor(context, chrome),
      body: body,
    ),
  );
}
