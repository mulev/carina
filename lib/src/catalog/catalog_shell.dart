import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../design_system/theme/colors.dart';
import '../layout/adaptive_layout.dart';
import '../layout/carina_breakpoints.dart';

/// The wide-window catalog: a standing rail, the grid, and the item pane when
/// the window is wide enough to hold one.
///
/// Pure layout — it holds no response, no controller and no state, which is
/// what makes the measured windows testable without a source. Widths come from
/// the layout facet because the pane threshold is their sum: a second copy
/// here would let the two drift apart.
class CatalogShell extends StatelessWidget {
  /// Places [rail], [grid] and [pane] in this window.
  const CatalogShell({
    required this.rail,
    required this.grid,
    super.key,
    this.pane,
    this.breakpoints = const CarinaBreakpoints(),
  });

  /// The source's own controls.
  final Widget rail;

  /// The level on screen.
  final Widget grid;

  /// The open item, when the window is above the computed threshold. Null both
  /// when no item is open and when the item belongs in a sheet — and then the
  /// grid takes the room the pane would have had.
  final Widget? pane;

  /// The thresholds the widths are read from.
  final CarinaBreakpoints breakpoints;

  @override
  Widget build(BuildContext context) {
    final layout = AdaptiveLayout.of(context, breakpoints: breakpoints);
    final divider = VerticalDivider(
      width: breakpoints.dividerWidth,
      thickness: breakpoints.dividerWidth,
      color: context.carinaColors.separator,
    );
    // Rail, grid, pane — a three-region traversal. Ordinal keys, not geometry:
    // an Arabic or Hebrew window mirrors the layout, and the rail is still
    // where the reader starts.
    return Row(
      children: [
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: SizedBox(width: layout.railWidth, child: rail),
        ),
        divider,
        Expanded(
          child: Semantics(
            container: true,
            sortKey: const OrdinalSortKey(2),
            child: Padding(
              // Half of the padding the layout's own arithmetic subtracts, on
              // each side: no width is typed here.
              padding: EdgeInsets.symmetric(
                horizontal: breakpoints.gridPadding / 2,
              ),
              child: grid,
            ),
          ),
        ),
        if (pane != null) ...[
          divider,
          Semantics(
            container: true,
            sortKey: const OrdinalSortKey(3),
            child: SizedBox(width: layout.detailWidth, child: pane),
          ),
        ],
      ],
    );
  }
}
