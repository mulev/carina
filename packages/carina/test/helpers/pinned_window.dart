import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

/// Pins the test binding's implicit view to [size] for the rest of the current
/// test, restoring it afterwards.
///
/// The harness's default view is 800x600 logical points. A test about layout
/// that does not say which window it is in is asserting against that accident,
/// so every layout case states its own window.
///
/// [size] is logical, and the physical size the view is given is [size] scaled
/// by [devicePixelRatio] — a case that needs a non-unit ratio (cover
/// resolution, image decoding) still gets the logical size it asked for. The
/// tear-down is registered here rather than left to the caller, which is what
/// makes this safe to call from a `setUp`.
void pinWindow(Size size, {double devicePixelRatio = 1.0}) {
  final view =
      TestWidgetsFlutterBinding.ensureInitialized()
            .platformDispatcher
            .implicitView!
        ..physicalSize = size * devicePixelRatio
        ..devicePixelRatio = devicePixelRatio;
  addTearDown(view.reset);
}
