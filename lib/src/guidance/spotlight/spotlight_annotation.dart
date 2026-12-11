import 'package:flutter/material.dart';

import '../../design_system/theme/radii.dart';
import '../../design_system/theme/spacing.dart';

/// Renders one step's sentence over the backdrop.
///
/// Announced as one live region, so a reader hears the sentence when the step
/// arrives rather than hearing nothing at all, which is what the donor did.
class SpotlightAnnotation extends StatelessWidget {
  /// A sentence drawn in [annotationStyle].
  const SpotlightAnnotation({
    required this.text,
    required this.annotationStyle,
    super.key,
    this.textAlign = TextAlign.center,
  });

  /// The step's sentence. App copy, resolved before it got here.
  final String text;

  /// The face it is drawn in. The app's choice: carina takes no font
  /// dependency of its own.
  final TextStyle annotationStyle;

  /// How the sentence is aligned inside its box.
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: text,
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: CarinaSpacing.md,
          vertical: CarinaSpacing.sm,
        ),
        decoration: BoxDecoration(borderRadius: CarinaRadii.mdAll),
        child: Text(text, style: annotationStyle, textAlign: textAlign),
      ),
    ),
  );
}
