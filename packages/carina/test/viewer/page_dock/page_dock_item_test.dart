// Ported from komiro's
// `test/features/reader/widgets/cbz_dock/cbz_dock_item_test.dart` — all 13
// cases, rename only.
import 'dart:io';
import 'dart:typed_data';

import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../helpers/carina_test_app.dart';

late Directory _tempDir;

Uint8List _jpegBytes() {
  final image = img.Image(width: 10, height: 14);
  img.fill(image, color: img.ColorRgb8(120, 80, 40));
  return Uint8List.fromList(img.encodeJpg(image));
}

String _writeFixture(String name) {
  final file = File('${_tempDir.path}/$name')..writeAsBytesSync(_jpegBytes());
  return file.path;
}

Future<void> _pumpItem(
  WidgetTester tester, {
  required int unitIndex,
  required String? imagePath,
  required bool isCurrent,
  required bool showLabel,
  double scale = 1.0,
  Offset translate = Offset.zero,
  double animationValue = 1.0,
}) => pumpCarinaApp(
  tester,
  child: PageDockItem(
    unitIndex: unitIndex,
    imagePath: imagePath,
    isCurrent: isCurrent,
    showLabel: showLabel,
    scale: scale,
    translate: translate,
    animation: AlwaysStoppedAnimation<double>(animationValue),
  ),
);

Transform _scaleTransform(WidgetTester tester) => tester.widget<Transform>(
  find.descendant(
    of: find.byType(PageDockItem),
    matching: find.byWidgetPredicate(
      (w) => w is Transform && w.alignment == Alignment.bottomCenter,
    ),
  ),
);

Transform _translateTransform(WidgetTester tester) => tester.widget<Transform>(
  find.descendant(
    of: find.byType(PageDockItem),
    matching: find.byWidgetPredicate(
      (w) => w is Transform && w.alignment == null,
    ),
  ),
);

Border? _thumbBorder(WidgetTester tester) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byType(PageDockItem),
      matching: find.byType(Container),
    ),
  );
  return (container.decoration! as BoxDecoration).border as Border?;
}

void main() {
  setUp(() {
    _tempDir = Directory.systemTemp.createTempSync('page_dock_item_test_');
  });

  tearDown(() {
    if (_tempDir.existsSync()) _tempDir.deleteSync(recursive: true);
  });

  group('PageDockItem', () {
    testWidgets('renders an image when imagePath is provided', (tester) async {
      final path = _writeFixture('p.jpg');
      await tester.runAsync(() async {
        await _pumpItem(
          tester,
          unitIndex: 2,
          imagePath: path,
          isCurrent: false,
          showLabel: false,
        );
        await tester.pump();
      });

      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('renders a placeholder when imagePath is null', (tester) async {
      await _pumpItem(
        tester,
        unitIndex: 2,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
      );

      expect(find.byType(Image), findsNothing);
      // The placeholder shows its 1-based unit number centred.
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('draws a current-unit border when isCurrent is true', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: true,
        showLabel: false,
      );

      expect(_thumbBorder(tester), isNotNull);
    });

    testWidgets('draws no border when isCurrent is false', (tester) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
      );

      expect(_thumbBorder(tester), isNull);
    });

    testWidgets('applies the supplied scale via Transform.scale', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
        scale: 0.7,
      );

      expect(
        _scaleTransform(tester).transform.storage[0],
        closeTo(0.7, 0.0001),
      );
    });

    testWidgets('scales about the bottom centre so thumbs grow upward', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
        scale: 0.7,
      );

      expect(_scaleTransform(tester).alignment, Alignment.bottomCenter);
    });

    testWidgets('applies a non-zero translate via Transform.translate', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
        translate: const Offset(12, -6),
      );

      final translate = _translateTransform(tester);
      expect(translate.transform.getTranslation().x, closeTo(12, 0.0001));
      expect(translate.transform.getTranslation().y, closeTo(-6, 0.0001));
    });

    testWidgets('collapses scale and translate as the entrance animates in', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
        scale: 0.8,
        translate: const Offset(20, -10),
        animationValue: 0,
      );

      // At progress 0 the effective scale and offset collapse to zero.
      expect(_scaleTransform(tester).transform.storage[0], closeTo(0, 0.0001));
      final translate = _translateTransform(tester);
      expect(translate.transform.getTranslation().x, closeTo(0, 0.0001));
      expect(translate.transform.getTranslation().y, closeTo(0, 0.0001));
    });

    testWidgets('shows the unit-number label below the thumb when showLabel', (
      tester,
    ) async {
      final path = _writeFixture('p.jpg');
      await tester.runAsync(() async {
        await _pumpItem(
          tester,
          unitIndex: 4,
          imagePath: path,
          isCurrent: false,
          showLabel: true,
        );
        await tester.pump();
      });

      // An image thumb has no centred number, so the label is the only "5".
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('hides the label on an image thumb when showLabel is false', (
      tester,
    ) async {
      final path = _writeFixture('p.jpg');
      await tester.runAsync(() async {
        await _pumpItem(
          tester,
          unitIndex: 4,
          imagePath: path,
          isCurrent: false,
          showLabel: false,
        );
        await tester.pump();
      });

      expect(find.text('5'), findsNothing);
    });

    testWidgets('the placeholder shows its number exactly once when labelled', (
      tester,
    ) async {
      await _pumpItem(
        tester,
        unitIndex: 4,
        imagePath: null,
        isCurrent: false,
        showLabel: true,
      );

      // The centred placeholder number is suppressed when the below-label
      // shows, so the unit number renders once, never duplicated.
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('renders the below-thumb label in the high-contrast label '
        'colour', (tester) async {
      await _pumpItem(
        tester,
        unitIndex: 4,
        imagePath: null,
        isCurrent: false,
        showLabel: true,
      );

      expect(
        tester.widget<Text>(find.text('5')).style!.color,
        CarinaColorScheme.light.label,
      );
    });

    testWidgets('renders the placeholder number in the high-contrast label '
        'colour', (tester) async {
      await _pumpItem(
        tester,
        unitIndex: 4,
        imagePath: null,
        isCurrent: false,
        showLabel: false,
      );

      expect(
        tester.widget<Text>(find.text('5')).style!.color,
        CarinaColorScheme.light.label,
      );
    });
  });
}
