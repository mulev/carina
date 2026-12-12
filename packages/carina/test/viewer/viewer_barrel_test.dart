// Imports only the facet barrel, and builds one symbol from every file it
// exports, so dropping an export fails here instead of silently shrinking the
// public API.
import 'dart:async';

import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubNavigator implements ViewerNavigator {
  @override
  ViewerPosition? get position => null;

  @override
  Stream<ViewerPosition> get positions => const Stream<ViewerPosition>.empty();

  @override
  bool get isAtStart => true;

  @override
  bool get isAtEnd => true;

  @override
  bool get hasSections => false;

  @override
  String? get resumeToken => null;

  @override
  Future<void> goToNext() async {}

  @override
  Future<void> goToPrevious() async {}

  @override
  Future<void> goToNextSection() async {}

  @override
  Future<void> goToPreviousSection() async {}

  @override
  Future<void> goToUnit(int unitIndex) async {}

  @override
  Future<void> restore(String token) async {}
}

void main() {
  test('every viewer file is reachable through package:carina/viewer.dart', () {
    final navigator = _StubNavigator();

    // viewer_navigator.dart
    expect(const ViewerPosition(progress: 0).progress, 0);
    expect(navigator.hasSections, isFalse);

    // viewer_slots.dart
    expect(const ViewerSlots().hasContents, isFalse);

    // viewer_chrome_controller.dart
    expect(
      (ViewerChromeController(onStateChanged: () {})..dispose()).isVisible,
      isFalse,
    );

    // viewer_scaffold.dart
    expect(
      ViewerScaffold(
        title: 'Item',
        navigator: navigator,
        renderer: (context, reportTap) => const SizedBox(),
        onClose: () {},
      ).title,
      'Item',
    );

    // viewer_controls_overlay.dart
    expect(
      ViewerControlsOverlay(
        visible: true,
        title: 'Item',
        navigator: navigator,
        onClose: () {},
        onInteraction: () {},
      ).visible,
      isTrue,
    );

    // viewer_top_bar.dart
    expect(
      ViewerTopBar(title: 'Item', onClose: () {}, onInteraction: () {}).title,
      'Item',
    );

    // viewer_bottom_bar.dart
    expect(
      ViewerBottomBar(navigator: navigator, onInteraction: () {}).position,
      isNull,
    );

    // page_dock/page_dock_lens.dart
    expect(PageDockItemTransform.rest.scale, pageDockMinScale);
    expect(PageDockLensField.empty.windowed, isEmpty);
    expect(
      pageDockLensScale(itemCenterX: 0, focalX: 0, sigmaPx: 10),
      pageDockMaxScale,
    );

    // page_dock/page_dock_item.dart
    expect(
      const PageDockItem(
        unitIndex: 0,
        imagePath: null,
        isCurrent: false,
        showLabel: true,
        scale: 1,
        animation: kAlwaysCompleteAnimation,
      ).unitIndex,
      0,
    );

    // page_dock/page_dock_strip.dart
    expect(PageDockStrip.stride, greaterThan(PageDockStrip.thumbWidth));

    // page_dock/page_dock.dart
    const thumbnail = PageThumbnail(unitIndex: 2, path: '/tmp/2.jpg');
    expect(
      PageDock(
        unitCount: 3,
        currentUnitIndex: 0,
        initialThumbnails: const {},
        thumbnails: const Stream<PageThumbnail>.empty(),
        onUnitSelected: (_) {},
        onDismiss: () {},
      ).unitCount,
      3,
    );
    expect(thumbnail.unitIndex, 2);
  });
}
