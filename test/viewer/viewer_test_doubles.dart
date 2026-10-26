// Shared doubles for the viewer suites. No mock generation spec lives here —
// see docs/05-testing/test-harness.md for the convention this file follows.
import 'dart:async';

import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';

/// A [ViewerNavigator] over a fixed number of units held in memory.
///
/// Records every navigation call so a test can assert what the chrome asked
/// for, and emits a [ViewerPosition] on each move so the chrome updates the
/// way it does over a real renderer.
class FakeViewerNavigator implements ViewerNavigator {
  /// Opens on [unitIndex] of [unitCount] units.
  FakeViewerNavigator({
    this.unitCount = 40,
    this.hasSections = true,
    this.sectionLabel,
    int unitIndex = 0,
  }) : _unitIndex = unitIndex {
    _position = _at(_unitIndex);
  }

  /// How many units this item has.
  final int unitCount;

  @override
  final bool hasSections;

  /// Reported verbatim as [ViewerPosition.sectionLabel].
  final String? sectionLabel;

  /// Unit indices handed to [goToUnit], in call order.
  final List<int> unitJumps = <int>[];

  /// Tokens handed to [restore], in call order.
  final List<String> restored = <String>[];

  /// How many times each step was asked for.
  int nextCalls = 0;

  /// How many times [goToPrevious] was called.
  int previousCalls = 0;

  /// How many times [goToNextSection] was called.
  int nextSectionCalls = 0;

  /// How many times [goToPreviousSection] was called.
  int previousSectionCalls = 0;

  final StreamController<ViewerPosition> _positions =
      StreamController<ViewerPosition>.broadcast();
  int _unitIndex;
  ViewerPosition? _position;

  @override
  ViewerPosition? get position => _position;

  @override
  Stream<ViewerPosition> get positions => _positions.stream;

  @override
  bool get isAtStart => _unitIndex <= 0;

  @override
  bool get isAtEnd => _unitIndex >= unitCount - 1;

  @override
  String? get resumeToken => 'fake:$_unitIndex';

  /// The unit the fake is showing.
  int get unitIndex => _unitIndex;

  @override
  Future<void> goToNext() async {
    nextCalls++;
    _moveTo(_unitIndex + 1);
  }

  @override
  Future<void> goToPrevious() async {
    previousCalls++;
    _moveTo(_unitIndex - 1);
  }

  @override
  Future<void> goToNextSection() async {
    nextSectionCalls++;
    _moveTo(_unitIndex + 5);
  }

  @override
  Future<void> goToPreviousSection() async {
    previousSectionCalls++;
    _moveTo(_unitIndex - 5);
  }

  @override
  Future<void> goToUnit(int unitIndex) async {
    unitJumps.add(unitIndex);
    _moveTo(unitIndex);
  }

  @override
  Future<void> restore(String token) async {
    restored.add(token);
    final index = int.tryParse(token.split(':').last);
    if (index != null) _moveTo(index);
  }

  /// Emits [position] without any navigation having happened, the way a
  /// renderer reports a scroll the chrome did not ask for.
  void emit(ViewerPosition position) {
    _position = position;
    _positions.add(position);
  }

  /// Closes the position stream.
  void dispose() {
    unawaited(_positions.close());
  }

  void _moveTo(int index) {
    _unitIndex = index.clamp(0, unitCount - 1);
    emit(_at(_unitIndex));
  }

  ViewerPosition _at(int index) => ViewerPosition(
    progress: unitCount <= 1 ? 0 : index / (unitCount - 1),
    unitIndex: index,
    unitCount: unitCount,
    sectionLabel: hasSections ? sectionLabel : null,
  );
}

/// A stand-in for the app's renderer: a plain surface that hands carina the
/// taps a test tells it to report.
///
/// A platform-view renderer reports taps out of band, outside Flutter's hit
/// test, which is the case [ViewerScaffold]'s filter exists for. [reportTapAt]
/// is that out-of-band channel.
class StubRenderer {
  ViewerTapReporter? _reportTap;

  /// Whether the scaffold has built this renderer yet.
  bool get isMounted => _reportTap != null;

  /// Hand to [ViewerScaffold.renderer].
  Widget build(BuildContext context, ViewerTapReporter reportTap) {
    _reportTap = reportTap;
    return const ColoredBox(color: Color(0xFF202020), child: SizedBox.expand());
  }

  /// Reports a tap at [position], in surface-local coordinates.
  void reportTapAt(Offset position) => _reportTap!(position);
}
