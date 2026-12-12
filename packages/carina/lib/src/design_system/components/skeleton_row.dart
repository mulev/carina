import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/radii.dart';
import '../theme/shadows.dart';
import '../theme/spacing.dart';
import 'loading_indicator.dart';

/// Stands in for one list row while its item loads.
///
/// A grey cover rectangle with a spinner, beside three grey bars where the
/// title, subtitle and detail line will be. Takes no parameters and renders no
/// text, so it needs nothing from the caller.
class CarinaSkeletonRow extends StatelessWidget {
  /// Creates one row placeholder.
  const CarinaSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.carinaColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: CarinaSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryBackground,
          borderRadius: CarinaRadii.mdAll,
          boxShadow: context.carinaShadows.card,
        ),
        child: Padding(
          padding: const EdgeInsets.all(CarinaSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 80,
                decoration: BoxDecoration(
                  color: colors.separator,
                  borderRadius: CarinaRadii.smAll,
                ),
                child: const Center(child: CarinaLoadingIndicator()),
              ),
              const SizedBox(width: CarinaSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bar(colors.separator, height: 14),
                    const SizedBox(height: CarinaSpacing.sm),
                    _bar(colors.separator, height: 14, width: 140),
                    const SizedBox(height: CarinaSpacing.sm),
                    _bar(colors.separator, height: 12, width: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(Color color, {required double height, double? width}) =>
      Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: color,
          borderRadius: CarinaRadii.xsAll,
        ),
      );
}
