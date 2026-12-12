import 'package:flutter/material.dart';

import '../../design_system/components/chip.dart';
import '../../items/item_kind.dart';

/// An item's kind, rendered as the design system's tinted chip.
///
/// Carina ships no kind list: [ItemKind] is the app's registry (see the `items`
/// facet). This widget only knows that a kind may carry a glyph, and that its
/// caller may want a live dot over that glyph.
class ItemKindChip extends StatelessWidget {
  /// Creates the chip for [kind].
  ///
  /// [kind] must carry an [ItemKind.icon]: both callers guard on it, and
  /// [CarinaChip]'s own `label != null || icon != null` assertion is what
  /// catches a kind that has neither.
  const ItemKindChip({
    required this.kind,
    super.key,
    this.showsLiveDot = false,
  });

  /// The kind whose glyph is drawn.
  final ItemKind kind;

  /// Overlays [CarinaChip]'s live dot. Not read off [kind]: two items of the
  /// same kind differ here — a downloaded and a streamed audiobook persist as
  /// one kind and are told apart by per-item delivery state.
  final bool showsLiveDot;

  /// Key applied to the chip this widget renders.
  static const chipKey = Key('carina_item_kind_chip');

  @override
  Widget build(BuildContext context) => CarinaChip(
    key: chipKey,
    icon: kind.icon,
    variant: CarinaChipVariant.tintedPrimary,
    liveDot: showsLiveDot,
  );
}
