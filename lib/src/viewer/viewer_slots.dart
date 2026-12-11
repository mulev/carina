import 'package:flutter/widgets.dart';

/// Builds a sheet body for `CarinaBottomSheet.show`, which owns the scrolling.
typedef ViewerSheetBuilder =
    Widget Function(BuildContext context, ScrollController scrollController);

/// Builds the surface the contents button opens over the renderer.
///
/// [dismiss] puts it away again: carina owns that the dock closes and the
/// chrome comes back, the app owns what the dock is made of.
typedef ViewerDockBuilder =
    Widget Function(BuildContext context, VoidCallback dismiss);

/// The app-supplied surfaces carina's viewer chrome opens.
///
/// A null builder removes its affordance: no [settingsSheet] means no
/// settings button, and neither [contentsSheet] nor [pageDock] means no
/// contents button.
@immutable
class ViewerSlots {
  /// Declares which surfaces this viewer offers. Every one is optional.
  const ViewerSlots({
    this.topBarActions,
    this.settingsSheet,
    this.contentsSheet,
    this.pageDock,
    this.transportRow,
  });

  /// Built into the top bar between the title and the settings button.
  ///
  /// The app's own affordances live here — read-aloud, bookmark, brightness.
  final List<Widget> Function(BuildContext context)? topBarActions;

  /// Opened as a modal bottom sheet by the settings button.
  ///
  /// The [ScrollController] comes from `CarinaBottomSheet.show` and must be
  /// passed into whatever scrolls, or dragging and scrolling fight each other.
  final ViewerSheetBuilder? settingsSheet;

  /// Opened as a draggable bottom sheet by the contents button. Same
  /// [ScrollController] contract as [settingsSheet].
  final ViewerSheetBuilder? contentsSheet;

  /// Shown over the renderer by the contents button *instead of*
  /// [contentsSheet] when both are supplied.
  ///
  /// A paged-image item picks the dock; a text item picks the sheet. Not a
  /// sheet, so no scroll controller.
  final ViewerDockBuilder? pageDock;

  /// Replaces the bottom bar's navigation row for as long as it returns
  /// non-null — the seam the donor apps' read-aloud transport occupies.
  final Widget? Function(BuildContext context)? transportRow;

  /// Whether the chrome has a contents affordance to offer at all.
  bool get hasContents => pageDock != null || contentsSheet != null;
}
