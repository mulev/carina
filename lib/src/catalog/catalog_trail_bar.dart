import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';
import '../l10n/carina_l10n_context.dart';
import 'catalog_crumb.dart';

/// The reader's position inside a source, drawn as one line of crumbs whose
/// earlier entries navigate.
///
/// It replaces the header's back chevron: every crumb but the last is
/// tappable, and the last is where the reader already is.
class CatalogTrailBar extends StatelessWidget {
  /// Draws [crumbs] as a trail.
  const CatalogTrailBar({
    required this.crumbs,
    required this.onCrumbTap,
    super.key,
  }) : assert(
         crumbs.length > 1,
         'The front page carries no trail; a host draws this from depth 2.',
       );

  /// The trail, front page first.
  final List<CatalogCrumb> crumbs;

  /// Walks the trail to the crumb at the given index.
  final ValueChanged<int> onCrumbTap;

  /// [body] with this trail above it, or [body] alone on the front page —
  /// which is where the trail starts and so carries none.
  ///
  /// The column stands whether there are crumbs or not, and the trail's slot
  /// is held by an empty box when there are none: [body] is then always the
  /// second child, so the list under it keeps its element — and the reader's
  /// place in it — on the frame a crumb appears. Returning [body] bare
  /// re-parents it, and the list jumps to the top whenever an item is opened.
  static Widget above({
    required List<CatalogCrumb> crumbs,
    required ValueChanged<int> onCrumbTap,
    required Widget body,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (crumbs.length > 1)
        CatalogTrailBar(crumbs: crumbs, onCrumbTap: onCrumbTap)
      else
        const SizedBox.shrink(),
      Expanded(child: body),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    // Everything after the front page is a word. The front page is a glyph: a
    // word of ours has no place in a line the source fills, and on a sheet
    // this glyph is the only way back to it, because a system back dismisses
    // the whole sheet.
    final words = crumbs.sublist(1);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
      child: Row(
        children: [
          _FrontPageCrumb(
            sourceName: crumbs.first.title,
            color: colors.secondaryLabel,
            onTap: () => onCrumbTap(0),
          ),
          const _Separator(),
          for (var i = 0; i < words.length - 1; i++) ...[
            Flexible(
              child: _Crumb(
                title: words[i].title,
                color: colors.secondaryLabel,
                onTap: () => onCrumbTap(i + 1),
              ),
            ),
            const _Separator(),
          ],
          // The current crumb gets the largest share of a line too narrow for
          // every crumb, so the ones before it ellipsize first and the last
          // one stays whole.
          Flexible(
            flex: words.length + 1,
            child: _Crumb(title: words.last.title, color: colors.label),
          ),
        ],
      ),
    );
  }
}

/// The source's front page: a glyph on screen, the source's name to a screen
/// reader.
class _FrontPageCrumb extends StatelessWidget {
  const _FrontPageCrumb({
    required this.sourceName,
    required this.color,
    required this.onTap,
  });

  final String sourceName;
  final Color color;
  final VoidCallback onTap;

  /// The tap action is the [Semantics] node's own, not the gesture's:
  /// `excludeSemantics` drops the subtree the [GestureDetector] contributed it
  /// to, and a button a screen reader cannot activate is not a button.
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.carinaL10n.catalogTrailFrontPage(sourceName),
    button: true,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: CarinaSpacing.minTouchTarget,
        width: CarinaSpacing.minTouchTarget,
        child: Center(child: Icon(Icons.home_outlined, size: 18, color: color)),
      ),
    ),
  );
}

class _Separator extends StatelessWidget {
  const _Separator();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.xs),
      child: Text(
        '›',
        style: CarinaTypography.footnote.copyWith(
          color: context.carinaColors.tertiaryLabel,
        ),
      ),
    ),
  );
}

class _Crumb extends StatelessWidget {
  const _Crumb({required this.title, required this.color, this.onTap});

  final String title;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // A footnote line of text is a 16-point tap target, and 44 is the floor.
    final label = SizedBox(
      height: CarinaSpacing.minTouchTarget,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: CarinaTypography.footnote.copyWith(color: color),
        ),
      ),
    );

    final tap = onTap;
    if (tap == null) {
      return Semantics(
        label: title,
        selected: true,
        excludeSemantics: true,
        child: label,
      );
    }

    return Semantics(
      label: title,
      button: true,
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: label,
      ),
    );
  }
}
