import 'package:carina/design_system.dart';
import 'package:carina/guidance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// iPhone 14 portrait — the smallest screen carina draws a note on.
const phone = Size(390, 844);

/// iPhone 16 portrait — the geometry fablum's deleted layout probe could never
/// resolve to a card: the widest gutter beside a 44pt control here is at worst
/// (393 − 44) / 2 = 174.5pt, over the probe's 140pt threshold.
const phone393 = Size(393, 852);

/// 11" iPad landscape — the widest screen in the set.
const tabletLandscape = Size(1194, 834);

/// A target with a 200pt gutter beside it — a card with room to spare.
const roomyTarget = Rect.fromLTWH(200, 300, 100, 40);

/// A full-bleed target with no gutter at all — a card pinned to the edges.
const bleedTarget = Rect.fromLTWH(0, 300, 390, 40);

/// The sentence under test. App copy, as every lesson's sentence is.
const noteMessage = 'Jump to any chapter.';

/// Pins the logical screen size, because the card's placement is geometry.
void useScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Mounts [note] over a full-screen tap sink, so "the note blocks nothing" is
/// asserted against something that would notice if it did.
Widget wrapNote(
  Widget note, {
  ThemeData? theme,
  bool reduceMotion = false,
  VoidCallback? onBackgroundTap,
}) => MaterialApp(
  theme: theme ?? CarinaTheme.light(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onBackgroundTap,
              child: const SizedBox.expand(),
            ),
          ),
          note,
        ],
      ),
    ),
  ),
);

/// A note over [target], carrying [noteMessage].
GuidanceNote buildNote({
  Rect target = roomyTarget,
  EdgeInsets obstructions = EdgeInsets.zero,
  VoidCallback? onDismiss,
}) => GuidanceNote(
  target: target,
  message: noteMessage,
  obstructions: obstructions,
  onDismiss: onDismiss ?? () {},
);
