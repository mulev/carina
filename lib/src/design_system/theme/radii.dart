import 'package:flutter/material.dart';

/// Corner-rounding constants and the [BorderRadius] forms built from them.
abstract final class CarinaRadii {
  /// Extra small: 4pt.
  static const double xs = 4;

  /// Small: 8pt.
  static const double sm = 8;

  /// Medium: 10pt.
  static const double md = 10;

  /// Large: 12pt.
  static const double lg = 12;

  /// Extra large: 16pt.
  static const double xl = 16;

  /// Extra small radius, all corners.
  static final BorderRadius xsAll = BorderRadius.circular(xs);

  /// Small radius, all corners.
  static final BorderRadius smAll = BorderRadius.circular(sm);

  /// Medium radius, all corners.
  static final BorderRadius mdAll = BorderRadius.circular(md);

  /// Large radius, all corners.
  static final BorderRadius lgAll = BorderRadius.circular(lg);

  /// Extra large radius, all corners.
  static final BorderRadius xlAll = BorderRadius.circular(xl);

  /// Medium radius, top corners only.
  static const BorderRadius mdTop = BorderRadius.only(
    topLeft: Radius.circular(md),
    topRight: Radius.circular(md),
  );

  /// Medium radius, bottom corners only.
  static const BorderRadius mdBottom = BorderRadius.only(
    bottomLeft: Radius.circular(md),
    bottomRight: Radius.circular(md),
  );
}
