import 'package:flutter/material.dart';

import '../design_system/components/chip.dart';
import '../design_system/theme/colors.dart';
import '../design_system/theme/radii.dart';
import '../design_system/theme/spacing.dart';
import 'catalog_entry.dart';

/// The count the source wrote, taken out of its own note:
/// "Alphabetical index of the 421 authors" → "421".
///
/// Null when the note holds no number, or more than one — carina would then be
/// choosing which number was meant, and a chosen number is an invented one. It
/// counts nothing itself.
String? catalogCountIn(String? note) {
  if (note == null) return null;
  final numbers = RegExp(r'\d+').allMatches(note);
  return numbers.length == 1 ? numbers.single[0] : null;
}

/// The source's ways in, as a row of chips in the source's own order.
///
/// Titles are rendered verbatim — never sorted, never translated, never
/// title-cased — and the only number on a chip is one the source wrote in its
/// own note.
class CatalogWaysInRow extends StatelessWidget {
  /// Draws [waysIn] as chips.
  const CatalogWaysInRow({
    required this.waysIn,
    required this.onTap,
    super.key,
  });

  /// The row before the source has answered: three neutral boxes at the height
  /// a chip will be, so nothing jumps when the real chips land.
  const CatalogWaysInRow.skeleton({super.key})
    : waysIn = const [],
      onTap = null;

  /// The ways in the source published.
  final List<CatalogEntry> waysIn;

  /// Walks into one way in. Null draws the skeleton.
  final void Function(CatalogEntry wayIn)? onTap;

  static const int _skeletonCount = 3;
  static const double _skeletonWidth = 96;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.sm),
    child: Row(
      children: onTap == null
          ? List.generate(_skeletonCount, (_) => _skeleton(context))
          : [
              for (final entry in waysIn)
                Padding(
                  padding: const EdgeInsets.only(right: CarinaSpacing.sm),
                  child: CatalogWayInChip(entry: entry, onTap: onTap!),
                ),
            ],
    ),
  );

  Widget _skeleton(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: CarinaSpacing.sm),
    child: ExcludeSemantics(
      child: Container(
        width: _skeletonWidth,
        height: CarinaChip.heightFor(MediaQuery.textScalerOf(context)),
        decoration: BoxDecoration(
          color: context.carinaColors.separator,
          borderRadius: CarinaRadii.lgAll,
        ),
      ),
    ),
  );
}

/// One way in, as the chip the source's own title and count make.
///
/// Drawn by the single-column band's horizontal row and by the wide window's
/// standing rail, so both say the same words in the same shape.
class CatalogWayInChip extends StatelessWidget {
  /// Draws [entry] as a chip.
  const CatalogWayInChip({required this.entry, required this.onTap, super.key});

  /// The way in the source published.
  final CatalogEntry entry;

  /// Walks into it.
  final void Function(CatalogEntry wayIn) onTap;

  @override
  Widget build(BuildContext context) {
    final count = catalogCountIn(entry.summary);
    final label = count == null ? entry.title : '${entry.title} $count';
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: CarinaRadii.lgAll,
        onTap: () => onTap(entry),
        // The chip is shorter than a touch target, so the target it sits in is
        // the one the design system requires of every control.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: CarinaSpacing.minTouchTarget,
            minWidth: CarinaSpacing.minTouchTarget,
          ),
          // The chip draws the label the reader hears, and says it once.
          child: ExcludeSemantics(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: 1,
              child: CarinaChip(label: label),
            ),
          ),
        ),
      ),
    );
  }
}
