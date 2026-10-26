/// Chrome for viewing one item, with the renderer supplied by the app.
///
/// Carina owns the affordances — that tapping the surface toggles the bars,
/// that a dock scrubs through units, that a button opens the contents. The
/// app owns what a unit is and what is inside the surfaces it fills.
library;

export 'src/viewer/viewer_bottom_bar.dart';
export 'src/viewer/viewer_chrome_controller.dart';
export 'src/viewer/viewer_controls_overlay.dart';
export 'src/viewer/viewer_navigator.dart';
export 'src/viewer/viewer_scaffold.dart';
export 'src/viewer/viewer_slots.dart';
export 'src/viewer/viewer_top_bar.dart';
export 'src/viewer/page_dock/page_dock_lens.dart';
export 'src/viewer/page_dock/page_dock.dart';
export 'src/viewer/page_dock/page_dock_item.dart';
export 'src/viewer/page_dock/page_dock_strip.dart';
