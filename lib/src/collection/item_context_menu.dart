import 'package:flutter/cupertino.dart';

import '../design_system/theme/colors.dart';
import 'item_action.dart';

/// The long press that opens [actions] over [child].
///
/// Carina owns the gesture, the platform treatment and the dismissal. Every
/// row is the app's.
class ItemContextMenu extends StatelessWidget {
  /// Wraps [child] in the long press that opens [actions].
  ///
  /// An empty [actions] renders [child] bare: an item the app offers nothing
  /// for has no menu to open.
  const ItemContextMenu({
    required this.actions,
    required Widget this.child,
    super.key,
  });

  /// The same rows without the gesture, for a guidance overlay to point at.
  const ItemContextMenu.sheet({required this.actions, super.key})
    : child = null;

  /// The rows this menu offers, in the order the app listed them.
  final List<ItemAction> actions;

  /// The cell the gesture sits on. Null renders the rows as a bare sheet.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final target = child;
    final rows = [
      for (final action in actions)
        CupertinoContextMenuAction(
          trailingIcon: action.icon,
          isDestructiveAction: action.isDestructive,
          onPressed: target == null || !action.isEnabled()
              ? null
              : () => _closeAndRun(context, action),
          child: Text(action.label(context)),
        ),
    ];

    if (target == null) {
      return _sheetOf(context, rows);
    }
    if (rows.isEmpty) {
      return target;
    }
    // The menu wants a fixed-size child: it rebuilds that child in three tree
    // locations at once (collapsed, in flight, expanded), and an unbounded one
    // lays out differently in each.
    return LayoutBuilder(
      builder: (context, constraints) => CupertinoContextMenu(
        actions: rows,
        child: SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: target,
        ),
      ),
    );
  }

  /// Hairline-separated rows in a rounded card — the shape iOS gives the real
  /// menu, so a guidance overlay teaching the gesture shows the same thing the
  /// gesture produces.
  Widget _sheetOf(BuildContext context, List<Widget> rows) {
    final border = context.carinaColors.separator;
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, row) in rows.indexed)
            if (index == 0)
              row
            else
              DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: border, width: 0.4)),
                ),
                child: row,
              ),
        ],
      ),
    );
  }

  void _closeAndRun(BuildContext context, ItemAction action) {
    Navigator.of(context, rootNavigator: true).pop();
    action.onInvoke();
  }
}
