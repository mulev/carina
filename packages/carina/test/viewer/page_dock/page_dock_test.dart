// Ported from fablum's `test/features/reader/widgets/cbz_page_dock_test.dart`
// — the 9 `CbzPageDock` widget cases, with `Stream<CbzThumbnailEvent>`
// becoming `Stream<PageThumbnail>`. Its 4 `cbzPageDockScale` cases are not
// ported: they test fablum's index-space gaussian, which carina replaces with
// komiro's pixel-space lens, already covered by page_dock_lens_test.dart.
//
// Also folds in komiro's `cbz_dock_meta_test.dart` (4 cases), since the meta
// strip is inlined here; its semantics case asserts the viewerUnitOfUnits key.
import 'dart:async';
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

Future<void> _pumpDock(
  WidgetTester tester, {
  required int unitCount,
  int currentUnitIndex = 0,
  Map<int, String> initialThumbnails = const {},
  Stream<PageThumbnail> thumbnails = const Stream<PageThumbnail>.empty(),
  ValueChanged<int>? onUnitSelected,
  VoidCallback? onDismiss,
  Duration autoDismissAfter = const Duration(seconds: 5),
}) => pumpCarinaApp(
  tester,
  child: PageDock(
    unitCount: unitCount,
    currentUnitIndex: currentUnitIndex,
    initialThumbnails: initialThumbnails,
    thumbnails: thumbnails,
    onUnitSelected: onUnitSelected ?? (_) {},
    onDismiss: onDismiss ?? () {},
    autoDismissAfter: autoDismissAfter,
  ),
);

/// Taps where a thumbnail is *painted* rather than where it is laid out.
///
/// The lens pushes thumbnails away from its focus inside the item's own box,
/// and the dock resolves a tap through that rendered geometry — so a tap at
/// the rest position would land on the neighbour, which is the regression
/// `pageDockVisualIndexAt` exists to prevent.
Future<void> _tapThumb(WidgetTester tester, int index) => tester.tap(
  find.descendant(
    of: find.byKey(ValueKey('page-dock-thumb-$index')),
    matching: find.byType(Container),
  ),
);

void main() {
  setUp(() {
    _tempDir = Directory.systemTemp.createTempSync('page_dock_test_');
  });

  tearDown(() {
    if (_tempDir.existsSync()) _tempDir.deleteSync(recursive: true);
    CarinaBottomDock.instance.value = 0;
  });

  group('PageDock', () {
    testWidgets('renders a placeholder per unit when nothing is ready', (
      tester,
    ) async {
      await _pumpDock(tester, unitCount: 4);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(Image), findsNothing);
      for (final label in ['1', '2', '3', '4']) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('renders an image where a thumbnail is already on disk', (
      tester,
    ) async {
      final path0 = _writeFixture('p0.jpg');
      final path2 = _writeFixture('p2.jpg');

      await tester.runAsync(() async {
        await _pumpDock(
          tester,
          unitCount: 4,
          initialThumbnails: {0: path0, 2: path2},
        );
        await tester.pump(const Duration(milliseconds: 400));
      });

      expect(find.byType(Image), findsNWidgets(2));
      expect(find.text('2'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('rebuilds a slot when the stream emits a thumbnail', (
      tester,
    ) async {
      final controller = StreamController<PageThumbnail>.broadcast();
      addTearDown(controller.close);
      final path3 = _writeFixture('p3.jpg');

      await _pumpDock(tester, unitCount: 5, thumbnails: controller.stream);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(Image), findsNothing);

      await tester.runAsync(() async {
        controller.add(PageThumbnail(unitIndex: 3, path: path3));
        await tester.pump();
        await tester.pump();
      });

      expect(find.byType(Image), findsOneWidget);
      // The strip labels every thumbnail, so the number under the slot stays;
      // what changes is the slot's source, which the donor read off the
      // vanished centred placeholder number.
      expect(
        tester
            .widget<PageDockItem>(
              find.byKey(const ValueKey('page-dock-thumb-3')),
            )
            .imagePath,
        path3,
      );
    });

    testWidgets('a tap on a ready slot reports that unit', (tester) async {
      final paths = {
        0: _writeFixture('p0.jpg'),
        1: _writeFixture('p1.jpg'),
        2: _writeFixture('p2.jpg'),
      };
      int? selected;

      await _pumpDock(
        tester,
        unitCount: 3,
        initialThumbnails: paths,
        onUnitSelected: (index) => selected = index,
      );
      await tester.pump(const Duration(milliseconds: 400));

      await _tapThumb(tester, 1);
      await tester.pump();

      expect(selected, 1);
    });

    testWidgets('a tap on a placeholder slot still reports that unit', (
      tester,
    ) async {
      int? selected;

      await _pumpDock(
        tester,
        unitCount: 3,
        onUnitSelected: (index) => selected = index,
      );
      await tester.pump(const Duration(milliseconds: 400));

      await _tapThumb(tester, 2);
      await tester.pump();

      expect(selected, 2);
    });

    testWidgets('a tap outside the dock dismisses it', (tester) async {
      var dismissed = false;

      await _pumpDock(tester, unitCount: 3, onDismiss: () => dismissed = true);
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tapAt(const Offset(10, 10));
      await tester.pump();

      expect(dismissed, isTrue);
    });

    testWidgets('scrolling resets the auto-dismiss timer', (tester) async {
      var dismissed = false;

      await _pumpDock(
        tester,
        unitCount: 40,
        onDismiss: () => dismissed = true,
        autoDismissAfter: const Duration(milliseconds: 400),
      );
      await tester.pump(const Duration(milliseconds: 350));

      await tester.drag(
        find.byKey(const ValueKey('page-dock-thumb-0')),
        const Offset(-200, 0),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(dismissed, isFalse);

      await tester.pump(const Duration(milliseconds: 500));
      expect(dismissed, isTrue);
    });

    testWidgets('auto-dismiss fires after the inactivity timeout', (
      tester,
    ) async {
      var dismissed = false;

      await _pumpDock(
        tester,
        unitCount: 3,
        onDismiss: () => dismissed = true,
        autoDismissAfter: const Duration(milliseconds: 300),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(dismissed, isTrue);
    });

    testWidgets('ignores stream events after dispose without throwing', (
      tester,
    ) async {
      final controller = StreamController<PageThumbnail>.broadcast();
      addTearDown(controller.close);

      await _pumpDock(tester, unitCount: 3, thumbnails: controller.stream);
      await tester.pump(const Duration(milliseconds: 400));

      await pumpCarinaApp(tester);
      controller.add(
        const PageThumbnail(unitIndex: 0, path: '/tmp/missing.jpg'),
      );
      await tester.pump();
    });
  });

  group('PageThumbnail', () {
    // Built through a function so the two instances are not const, and so Dart
    // does not canonicalise them into one object — const instances with equal
    // fields ARE identical, which would hide the identity semantics this pins.
    PageThumbnail thumbnailFor(int index) =>
        PageThumbnail(unitIndex: index, path: '/tmp/$index.jpg');

    test('carries the unit index and the path the app wrote', () {
      const thumbnail = PageThumbnail(unitIndex: 2, path: '/tmp/2.jpg');

      expect(thumbnail, isA<PageThumbnail>());
      expect(thumbnail.unitIndex, 2);
      expect(thumbnail.path, '/tmp/2.jpg');
    });

    test('compares by identity — the dock never holds two to compare', () {
      expect(thumbnailFor(2) == thumbnailFor(2), isFalse);
    });
  });

  group('PageDock meta strip', () {
    testWidgets('renders "{current} / {total}" with a 1-based current', (
      tester,
    ) async {
      await _pumpDock(tester, unitCount: 200);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('1 / 200'), findsOneWidget);
    });

    testWidgets('tracks the current unit index', (tester) async {
      await _pumpDock(tester, unitCount: 200, currentUnitIndex: 30);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('31 / 200'), findsOneWidget);
    });

    testWidgets('renders the count in the high-contrast label colour', (
      tester,
    ) async {
      await _pumpDock(tester, unitCount: 200);
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        tester.widget<Text>(find.text('1 / 200')).style!.color,
        CarinaColorScheme.light.label,
      );
    });

    testWidgets('exposes a localized "Page N of M" semantics label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pumpDock(tester, unitCount: 200);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.bySemanticsLabel('Page 1 of 200'), findsOneWidget);
      handle.dispose();
    });
  });

  group('PageDock bottom edge', () {
    testWidgets('publishes its height while mounted and zero on dispose', (
      tester,
    ) async {
      await _pumpDock(tester, unitCount: 10);
      await tester.pump(const Duration(milliseconds: 400));

      expect(CarinaBottomDock.instance.value, greaterThan(0));

      await pumpCarinaApp(tester);
      await tester.pump();

      expect(CarinaBottomDock.instance.value, 0);
    });
  });
}
