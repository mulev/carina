// Ported from komiro's
// `test/features/reader/widgets/cbz_dock/cbz_dock_strip_test.dart` — both
// cases, rename only.
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

Future<void> _pumpStrip(
  WidgetTester tester, {
  required int unitCount,
  required int currentUnitIndex,
  double? pointerDx,
  ScrollController? controller,
}) => pumpCarinaApp(
  tester,
  child: SizedBox(
    height: 140,
    child: PageDockStrip(
      scrollController: controller ?? ScrollController(),
      unitCount: unitCount,
      currentUnitIndex: currentUnitIndex,
      thumbnails: const {},
      pointerDx: pointerDx,
      animation: kAlwaysCompleteAnimation,
    ),
  ),
);

void main() {
  group('PageDockStrip', () {
    testWidgets('renders one labelled thumbnail per unit', (tester) async {
      await _pumpStrip(tester, unitCount: 5, currentUnitIndex: 0);
      await tester.pump();

      final items = tester.widgetList<PageDockItem>(find.byType(PageDockItem));
      expect(items.length, 5);
      expect(items.every((item) => item.showLabel), isTrue);
    });

    testWidgets('the lens magnifies the current unit when no finger is down', (
      tester,
    ) async {
      await _pumpStrip(tester, unitCount: 5, currentUnitIndex: 2);
      await tester.pump();

      final peak = tester
          .widgetList<PageDockItem>(find.byType(PageDockItem))
          .reduce((a, b) => a.scale >= b.scale ? a : b);
      expect(peak.unitIndex, 2);
    });
  });
}
