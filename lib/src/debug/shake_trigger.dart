/// A single accelerometer reading, in m/s².
///
/// Deliberately a record and not a plugin type: carina depends on no sensor
/// package, so an app adapts whatever its own sensor plugin emits.
typedef CarinaAcceleration = ({double x, double y, double z});

/// The magnitude at or above which a reading counts as a shake.
const double kCarinaShakeThreshold = 15;

/// Emits once per reading whose largest absolute axis reaches [threshold].
///
/// Magnitude is the peak axis rather than the vector sum, so a device resting
/// flat — a steady 9.8 on one axis — never trips the default threshold.
///
/// Feed it the app's own sensor stream and pass the result to
/// `CarinaDebugOverlay.triggers`:
///
/// ```dart
/// carinaShakeTrigger(
///   accelerometerEventStream().map((e) => (x: e.x, y: e.y, z: e.z)),
/// )
/// ```
Stream<void> carinaShakeTrigger(
  Stream<CarinaAcceleration> readings, {
  double threshold = kCarinaShakeThreshold,
}) => readings
    .where((reading) => _peakAxis(reading) >= threshold)
    .map<void>((_) {});

double _peakAxis(CarinaAcceleration reading) => [
  reading.x,
  reading.y,
  reading.z,
].map((axis) => axis.abs()).reduce((a, b) => a > b ? a : b);
