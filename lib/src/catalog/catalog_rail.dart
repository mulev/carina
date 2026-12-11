import 'package:flutter/material.dart';

import '../design_system/theme/spacing.dart';
import 'catalog_entry.dart';
import 'catalog_ways_in_row.dart';

/// The source's own controls, standing beside the grid: its name, its search
/// field, its two filter pills and its ways in.
///
/// It holds what the single-column band's chip row holds and nothing else —
/// nothing is invented to fill the space, and a way in the source did not
/// publish is simply absent. Only the ways in scroll, and only when the source
/// published more of them than fit: the name, the field and the pills never
/// scroll away.
class CatalogRail extends StatelessWidget {
  /// Stands [name], [search], [pills] and [waysIn] beside the grid.
  const CatalogRail({
    required this.name,
    required this.waysIn,
    required this.onWayInTap,
    super.key,
    this.search,
    this.pills,
  });

  /// The source's name with its chevron — the same tappable control the
  /// single-column band puts in the title bar, so the switcher opens over the
  /// rail rather than over the grid it is about to change.
  final Widget name;

  /// Null where the source publishes no search service: a field that cannot
  /// search is worse than no field.
  final Widget? search;

  /// Null where this source answers neither filter question.
  final Widget? pills;

  /// The ways in the source published.
  final List<CatalogEntry> waysIn;

  /// Walks into one way in.
  final void Function(CatalogEntry wayIn) onWayInTap;

  /// The height the pinned shape needs before it is worth pinning: the name,
  /// the field, the two pills with the gaps between them, the hairline, and
  /// one way-in chip under it. Below this — a freeform window can be 360
  /// points tall — the head alone is taller than the window, and a rail that
  /// pinned it there would clip the ways in instead of showing them.
  static const double _pinnedHeadFloor =
      CarinaSpacing.lg * 2 +
      CarinaSpacing.minTouchTarget * 4 +
      CarinaSpacing.md * 2 +
      1 +
      CarinaSpacing.sm * 2 +
      CarinaSpacing.minTouchTarget;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxHeight >= _pinnedHeadFloor
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._head(),
              Expanded(child: _waysIn()),
            ],
          )
        // One scrolling piece: the head cannot stand in a window this short,
        // and the ways in are what the reader came to the rail for. It scrolls
        // as one child rather than as a list, because a list is virtualised
        // however short it is: in a window a keyboard has left nothing of, a
        // `ListView` builds none of its head, and disposing it takes the field
        // the reader is typing into — and the text input connection their next
        // keystroke would arrive on — with it (`fablum-4v3d`).
        : SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [..._head(), _waysInChips()],
            ),
          ),
  );

  /// The source's name, its field and its pills — pinned above the ways in
  /// wherever there is room for them.
  List<Widget> _head() => [
    Padding(padding: const EdgeInsets.all(CarinaSpacing.lg), child: name),
    if (search != null)
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
        child: search,
      ),
    if (pills != null) ...[
      const SizedBox(height: CarinaSpacing.md),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
        child: pills,
      ),
    ],
    const SizedBox(height: CarinaSpacing.md),
    const Divider(height: 1),
  ];

  /// The ways in, each its own row of the list that scrolls under the head.
  Widget _waysIn() => ListView(
    padding: const EdgeInsets.symmetric(
      horizontal: CarinaSpacing.lg,
      vertical: CarinaSpacing.sm,
    ),
    children: _chips(),
  );

  /// The same chips as one block, for the shape where the whole rail scrolls.
  Widget _waysInChips() => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: CarinaSpacing.lg,
      vertical: CarinaSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _chips(),
    ),
  );

  List<Widget> _chips() => [
    for (final entry in waysIn)
      Padding(
        padding: const EdgeInsets.only(bottom: CarinaSpacing.sm),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: CatalogWayInChip(entry: entry, onTap: onWayInTap),
        ),
      ),
  ];
}
