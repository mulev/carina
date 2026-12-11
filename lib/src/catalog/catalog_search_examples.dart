import 'package:flutter/material.dart';

import '../design_system/theme/colors.dart';
import '../design_system/theme/spacing.dart';
import '../design_system/theme/typography.dart';

/// The queries a source publishes as examples, as tappable rows.
///
/// No heading: the source wrote none, and a title of ours above its words
/// would be carina explaining the source to itself. The strings are rendered
/// verbatim — never translated, never title-cased, never sorted.
class CatalogSearchExamples extends StatelessWidget {
  /// Draws [examples] as rows.
  const CatalogSearchExamples({
    required this.examples,
    required this.onExampleTap,
    super.key,
  });

  /// The source's own example queries, in its own order.
  final List<String> examples;

  /// Runs the example that was tapped.
  final ValueChanged<String> onExampleTap;

  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: const EdgeInsets.symmetric(vertical: CarinaSpacing.sm),
    itemCount: examples.length,
    itemBuilder: (context, index) {
      final example = examples[index];
      return ListTile(
        leading: Icon(Icons.search, color: context.carinaColors.secondaryLabel),
        title: Text(
          example,
          style: CarinaTypography.body.copyWith(
            color: context.carinaColors.label,
          ),
        ),
        onTap: () => onExampleTap(example),
      );
    },
  );
}
