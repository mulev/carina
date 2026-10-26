/// Store-asset capture for apps built on carina.
///
/// The app declares the shots, writes the scenes, stages the fixtures and
/// names the locales; this package walks them, holds each finished screen
/// still, and lets the host photograph the device. Nothing app-shaped lives
/// here, which is why every one of those arrives as a parameter.
///
/// Take it as a `dev_dependency`, never a `dependency`: it depends on
/// `flutter_test`, which belongs in no release graph.
library;

export 'src/shot_capture.dart';
export 'src/shot_capture_command.dart';
export 'src/shot_catalog.dart';
export 'src/shot_driver.dart';
export 'src/shot_fixture_root.dart';
export 'src/shot_guard.dart';
export 'src/shot_locales.dart';
export 'src/shot_protocol.dart';
export 'src/shot_readiness.dart';
export 'src/shot_scene.dart';
