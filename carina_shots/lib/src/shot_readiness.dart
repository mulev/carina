import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// How long the platform keeps drawing the keyboard after the view insets
/// have already reached zero.
///
/// Android 15 animates the IME window out on its own clock, so a shot taken
/// the instant the insets clear still has a keyboard in it — measured on a
/// Redmi A5.
const Duration _imeSlideOut = Duration(milliseconds: 700);

/// Pumps frames until [condition] holds, then returns.
///
/// Throws [StateError] naming [description] when it never does, so a capture
/// that would have photographed a half-built screen fails instead.
Future<void> pumpUntilShotReady(
  WidgetTester tester,
  bool Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 30),
  Duration step = const Duration(milliseconds: 100),
}) async {
  var elapsed = Duration.zero;
  while (elapsed < timeout) {
    await tester.pump(step);
    if (condition()) return;
    elapsed += step;
  }
  throw StateError('waited $timeout for $description, which never happened');
}

/// Waits until every image on screen has decoded pixels.
///
/// `Image` builds a `RawImage` whose `image` stays null until the bytes are
/// decoded, so this is true exactly when the screen would photograph with
/// real artwork instead of empty boxes. Thirty seconds, because a cold first
/// locale decodes a whole screen of thumbnails at once.
///
/// Scenes never call this — the capture loop runs it after every `arrange`.
Future<void> pumpUntilImagesReady(
  WidgetTester tester, {
  Duration timeout = const Duration(seconds: 30),
}) => pumpUntilShotReady(
  tester,
  () => tester
      .widgetList<RawImage>(find.byType(RawImage))
      .every((image) => image.image != null),
  description: 'every image on screen to decode',
  timeout: timeout,
);

/// Drops focus and returns once no keyboard is left in the picture.
///
/// [host] is any widget on the screen being photographed; its `MediaQuery` is
/// the one whose insets the keyboard moves.
Future<void> dismissKeyboardForShot(WidgetTester tester, Finder host) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await pumpUntilShotReady(
    tester,
    () => MediaQuery.viewInsetsOf(tester.element(host)).bottom == 0,
    description: 'the keyboard insets to clear',
  );
  await tester.pump(_imeSlideOut);
  await tester.pumpAndSettle();
}
