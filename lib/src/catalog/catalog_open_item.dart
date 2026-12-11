import 'dart:async';

import 'package:flutter/widgets.dart';

/// What a surface needs to draw one open item: its title and the page itself,
/// built against whichever scroll controller the host gives it.
@immutable
final class CatalogItemPageSpec {
  /// One open item, as the host describes it.
  const CatalogItemPageSpec({required this.title, required this.body});

  /// What the open item is called, for the trail's crumb and the sheet's head.
  final String title;

  /// Builds the page against the host's scroll controller, or against null
  /// where the host has none.
  final Widget Function(ScrollController? scrollController) body;
}

/// The item a surface has open: which one, how far into it the reader has
/// read, and the completer an acquire awaits until it closes.
///
/// Where the item is *drawn* — a right-hand pane beside the grid, or a sheet
/// over the list — stays with the surface, because only a surface can push a
/// route. What is open, and where the reader is inside it, is this: the page,
/// its scroll offset, the controllers that carry that offset across the
/// pane-to-sheet swap, and the completer are made and dropped together.
///
/// That togetherness is the point. Beside a pane the grid stays live, so
/// tapping a second tile while an item is open is ordinary interaction; with
/// these pieces lying loose in a surface's state, the second item keeps the
/// first item's scroll position and the first item's `await` never returns.
class CatalogOpenItem {
  CatalogItemPageSpec? _page;
  Completer<void>? _closed;
  double _offset = 0;
  ScrollController? _paneScroll;
  ScrollController? _sheetScroll;

  /// True while this item is drawn as a sheet route rather than as a pane.
  /// The surface owns the route; this is the record of which shape is up.
  bool sheetIsUp = false;

  /// The page on screen, or null when no item is open.
  CatalogItemPageSpec? get page => _page;

  /// Whether an item is open at all.
  bool get isOpen => _page != null;

  /// How far into the page the reader has read, kept across the swap.
  double get offset => _offset;

  /// Opens [page] and completes when it is closed.
  ///
  /// The item already open is finished first: its `await` returns, and its
  /// pane controller goes with it so the new page opens at its own top.
  Future<void> show(CatalogItemPageSpec page) {
    finish();
    _page = page;
    _closed = Completer<void>();
    return _closed!.future;
  }

  /// Drops the open item and lets [show]'s caller return.
  void finish() {
    disposePaneScroll();
    _page = null;
    _offset = 0;
    _completeClosed();
  }

  /// Releases what this owns without finishing an item that is still drawn —
  /// what a surface being disposed needs, since a rebuild asked for from
  /// `dispose` is an error.
  void dispose() {
    disposePaneScroll();
    _completeClosed();
  }

  /// Lets the `await` in the acquire return, once.
  void _completeClosed() {
    final closed = _closed;
    _closed = null;
    if (closed != null && !closed.isCompleted) closed.complete();
  }

  /// The pane's own controller, opened where the item was last left: the
  /// listener keeps the offset current as it is read, so by the time a window
  /// has crossed the threshold the old host is already gone.
  ScrollController paneScroll() =>
      _paneScroll ??= ScrollController(initialScrollOffset: _offset)
        ..addListener(() => _remember(_paneScroll));

  /// The sheet's own drag controller, put back where the pane was left and
  /// watched while the sheet is up. A sheet's builder runs on every drag
  /// frame, so the listener is attached once per sheet.
  ScrollController sheetScroll(ScrollController controller) {
    if (identical(_sheetScroll, controller)) return controller;
    _sheetScroll = controller..addListener(() => _remember(controller));
    final offset = _offset;
    if (offset > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!controller.hasClients) return;
        controller.jumpTo(offset.clamp(0, controller.position.maxScrollExtent));
      });
    }
    return controller;
  }

  /// Forgets the sheet's controller, which belongs to the route that just
  /// closed.
  void dropSheetScroll() => _sheetScroll = null;

  /// Drops the pane's controller, which the sheet replaces.
  void disposePaneScroll() {
    _paneScroll?.dispose();
    _paneScroll = null;
  }

  void _remember(ScrollController? controller) {
    if (controller != null && controller.hasClients) {
      _offset = controller.offset;
    }
  }
}
