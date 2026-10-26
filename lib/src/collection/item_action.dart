import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show MaterialLocalizations;

import '../l10n/carina_l10n_context.dart';

/// Resolves a row's label against the ambient localizations — carina's for the
/// rows carina names, Material's where Flutter already ships the word.
typedef ItemActionLabel = String Function(BuildContext context);

/// The rows one item offers. The app writes this; carina never does.
typedef ItemActionsBuilder<T> = List<ItemAction> Function(T item);

/// One row in an item's long-press menu.
///
/// A description with a callback and nothing else: no repository, no dialog,
/// no business rule. Carina owns that a long press opens a menu; the app owns
/// what is in it.
class ItemAction {
  /// A row the app names itself — "Water", "Mark as read", anything.
  ItemAction({
    required String label,
    required this.onInvoke,
    String? id,
    this.icon,
    this.isDestructive = false,
    this.isEnabled = alwaysEnabled,
  }) : id = id ?? label,
       label = ((_) => label);

  ItemAction._({
    required this.id,
    required this.label,
    required this.icon,
    required this.isDestructive,
    required this.isEnabled,
    required this.onInvoke,
  });

  /// The destructive row every collection app has. Carina supplies the label,
  /// the glyph and the red; [onInvoke] is the app's.
  ///
  /// The label comes from [MaterialLocalizations], which already ships the
  /// word in every locale Flutter supports, so the row costs carina no key.
  factory ItemAction.delete({
    required FutureOr<void> Function() onInvoke,
    bool Function() isEnabled = alwaysEnabled,
  }) => ItemAction._(
    id: deleteId,
    label: (context) => MaterialLocalizations.of(context).deleteButtonTooltip,
    icon: CupertinoIcons.delete,
    isDestructive: true,
    isEnabled: isEnabled,
    onInvoke: onInvoke,
  );

  /// The row that sends the user to an item's details. Flutter ships no
  /// equivalent word, so this one reads carina's own string.
  factory ItemAction.edit({
    required FutureOr<void> Function() onInvoke,
    bool Function() isEnabled = alwaysEnabled,
  }) => ItemAction._(
    id: editId,
    label: (context) => context.carinaL10n.collectionActionEdit,
    icon: CupertinoIcons.pencil,
    isDestructive: false,
    isEnabled: isEnabled,
    onInvoke: onInvoke,
  );

  /// The id [ItemAction.delete] carries.
  static const String deleteId = 'carina.delete';

  /// The id [ItemAction.edit] carries.
  static const String editId = 'carina.edit';

  /// The default [isEnabled] predicate: the row is always offered.
  static bool alwaysEnabled() => true;

  /// Stable across items, so a selection can match one item's row to
  /// another's. Defaults to the label for app-declared rows.
  final String id;

  /// The row's text, resolved at build time against the ambient locale.
  final ItemActionLabel label;

  /// The glyph beside the label. Null renders the row without one.
  final IconData? icon;

  /// Whether the row reads as destructive — red text, and the platform's own
  /// emphasis.
  final bool isDestructive;

  /// Asked once per build. A disabled row is rendered inert, not hidden — the
  /// affordance stays where the user learned it.
  final bool Function() isEnabled;

  /// What the row does. Entirely the app's.
  final FutureOr<void> Function() onInvoke;
}

/// The rows a whole selection offers: every id that **every** selected item
/// offers and that is enabled for all of them, in the first item's order.
///
/// Invoking a composed row runs each selected item's own callback in selection
/// order. Carina fans the gesture out; the app's callbacks do the work, so a
/// bulk delete is still the app's delete, run N times.
List<ItemAction> composeSelectionActions<T>(
  List<T> selection,
  ItemActionsBuilder<T> actionsFor,
) {
  if (selection.isEmpty) {
    return const [];
  }
  final perItem = [for (final item in selection) actionsFor(item)];
  assert(
    perItem.every(
      (rows) => rows.map((row) => row.id).toSet().length == rows.length,
    ),
    "ItemAction ids must be unique within one item's menu",
  );
  final composed = <ItemAction>[];
  for (final candidate in perItem.first) {
    final matches = [
      for (final rows in perItem)
        ...rows.where((row) => row.id == candidate.id),
    ];
    if (matches.length != perItem.length) {
      continue; // not offered by every selected item
    }
    if (matches.any((row) => !row.isEnabled())) {
      continue; // disabled for at least one
    }
    composed.add(
      ItemAction._(
        id: candidate.id,
        label: candidate.label,
        icon: candidate.icon,
        isDestructive: candidate.isDestructive,
        isEnabled: ItemAction.alwaysEnabled,
        onInvoke: () async {
          for (final row in matches) {
            await row.onInvoke();
          }
        },
      ),
    );
  }
  return composed;
}
