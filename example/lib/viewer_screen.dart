import 'dart:async';

import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';

import 'plant.dart';

/// One open plant: this app's content, carina's chrome.
///
/// Carina never opens a file or decodes a format — [PlantPages] is
/// the seam where your renderer goes. Replace the placeholder pages with it
/// and the chrome keeps working unchanged.
class PlantViewerScreen extends StatefulWidget {
  /// Opens [item].
  const PlantViewerScreen({required this.item, super.key});

  /// What is on screen.
  final Plant item;

  @override
  State<PlantViewerScreen> createState() => _PlantViewerScreenState();
}

class _PlantViewerScreenState extends State<PlantViewerScreen> {
  final _controller = PageController();
  late final _navigator = PlantPages(_controller, pageCount: 3);

  @override
  void dispose() {
    _navigator.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ViewerScaffold(
    title: widget.item.title,
    navigator: _navigator,
    onClose: () => Navigator.of(context).pop(),
    renderer: (context, reportTap) => PageView.builder(
      controller: _controller,
      itemCount: 3,
      onPageChanged: _navigator.onPageChanged,
      itemBuilder: (context, index) =>
          Center(child: Text('${widget.item.title} — page ${index + 1}')),
    ),
  );
}

/// Drives a [PageView] for carina's viewer chrome.
///
/// The twelve members below are the whole conversation between the chrome and
/// the content: the chrome asks where it is and tells it where to go, and
/// knows nothing else about what is being shown.
class PlantPages implements ViewerNavigator {
  /// Navigates [controller] over [pageCount] pages.
  PlantPages(this.controller, {required this.pageCount});

  /// The controller the renderer's `PageView` runs on.
  final PageController controller;

  /// How many pages the item has.
  final int pageCount;

  final _positions = StreamController<ViewerPosition>.broadcast();
  int _index = 0;

  /// Reports a page turn the user made by swiping.
  void onPageChanged(int index) {
    _index = index;
    _positions.add(_at(index));
  }

  /// Closes the position stream.
  void dispose() => _positions.close().ignore();

  @override
  ViewerPosition? get position => _at(_index);

  @override
  Stream<ViewerPosition> get positions => _positions.stream;

  @override
  bool get isAtStart => _index == 0;

  @override
  bool get isAtEnd => _index == pageCount - 1;

  @override
  bool get hasSections => false;

  @override
  Future<void> goToNext() => goToUnit(_index + 1);

  @override
  Future<void> goToPrevious() => goToUnit(_index - 1);

  @override
  Future<void> goToNextSection() async {}

  @override
  Future<void> goToPreviousSection() async {}

  @override
  Future<void> goToUnit(int unitIndex) async {
    final target = unitIndex.clamp(0, pageCount - 1);
    onPageChanged(target);
    await controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  String? get resumeToken => '$_index';

  @override
  Future<void> restore(String token) => goToUnit(int.tryParse(token) ?? 0);

  ViewerPosition _at(int index) => ViewerPosition(
    progress: pageCount <= 1 ? 1 : index / (pageCount - 1),
    unitIndex: index,
    unitCount: pageCount,
  );
}
