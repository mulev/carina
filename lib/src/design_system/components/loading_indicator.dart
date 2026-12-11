import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// The framework's spinner, at the size its caller asks for.
///
/// Every indeterminate wait in carina draws this rather than a bare
/// [CircularProgressIndicator], so stroke weight and colour stay in one place.
class CarinaLoadingIndicator extends StatelessWidget {
  /// Creates a spinner [size] points across.
  const CarinaLoadingIndicator({
    super.key,
    this.size = 20,
    this.strokeWidth = 2,
    this.color,
  });

  /// Width and height of the spinner's box.
  final double size;

  /// Thickness of the ring.
  final double strokeWidth;

  /// Ring colour. Defaults to the theme's primary.
  final Color? color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(
      strokeWidth: strokeWidth,
      valueColor: AlwaysStoppedAnimation<Color>(
        color ?? context.carinaColors.primary,
      ),
    ),
  );
}
