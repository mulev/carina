import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Binding that drops phantom [Offset.zero] pointer events injected by iOS
/// `FlutterViewController.scrollViewShouldScrollToTop:` on iPadOS 26.1+.
///
/// Workaround for https://github.com/flutter/flutter/issues/177992. Extend it
/// to add your own binding behaviour and pass the constructor through
/// `CarinaConfig.createBinding`; a Flutter process can only ever construct one
/// binding, and it must be the first thing it constructs, so this is the only
/// point at which an app can install its own.
class CarinaWidgetsBinding extends WidgetsFlutterBinding {
  static bool _initialized = false;

  /// Constructs the binding if the process has none yet, and returns the live
  /// one either way.
  ///
  /// [create] supplies an app's subclass. It is consulted only when a binding
  /// has to be built: a second one is what [BindingBase] throws on, so a
  /// process that already has a binding — a test suite, a host that booted
  /// Flutter itself — keeps the one it has.
  static WidgetsBinding ensureInitialized({
    CarinaWidgetsBinding Function()? create,
  }) {
    if (!_initialized) {
      _initialized = true;
      // Null in a release or profile build, where no binding type is
      // recorded, and null in a debug build that has not constructed one yet.
      // Both mean "there is nothing to keep, build it".
      if (BindingBase.debugBindingType() == null) {
        if (create == null) {
          CarinaWidgetsBinding();
        } else {
          create();
        }
      }
    }
    return WidgetsBinding.instance;
  }

  /// Whether [event] is one of the phantom taps the workaround drops.
  @visibleForTesting
  static bool isPhantomZeroPointer(PointerEvent event) =>
      (event is PointerDownEvent || event is PointerUpEvent) &&
      event.position == Offset.zero;

  @override
  void handlePointerEvent(PointerEvent event) {
    if (isPhantomZeroPointer(event)) return;
    super.handlePointerEvent(event);
  }
}
