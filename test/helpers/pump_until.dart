import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Pumps frames until [condition] returns true, then returns.
///
/// The bounded-wait primitive behind [pumpUntilFound] and [pumpUntilGone], and
/// the escape hatch for conditions a [Finder] cannot express — a route's
/// transition having finished, a row having been committed to the database.
/// [condition] may be synchronous or asynchronous; an async one is awaited
/// between pumps, so it can query storage.
///
/// Time is accumulated from the pump [step] rather than the wall clock, so the
/// timeout is deterministic under the fake-async clock used by widget tests as
/// well as on a real device. Throws [StateError] naming [description] if
/// [condition] is still false after [timeout].
Future<void> pumpUntil(
  WidgetTester tester,
  FutureOr<bool> Function() condition, {
  required String description,
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 100),
}) async {
  var elapsed = Duration.zero;
  while (elapsed < timeout) {
    await tester.pump(step);
    if (await condition()) return;
    elapsed += step;
  }
  throw StateError('pumpUntil: $description not satisfied within $timeout');
}

/// Pumps frames until [finder] matches at least one widget, then returns.
///
/// Use this instead of [WidgetTester.pumpAndSettle] when the screen under test
/// shows a framework-owned, *indeterminate* spinner (a value-less
/// [CircularProgressIndicator]) backed by an unbounded async load — for example
/// Flutter's `LicensePage`, which loads licenses on a secondary isolate.
/// `pumpAndSettle` never returns there because the spinner schedules frames
/// forever, so the test hangs. This bounded wait asserts navigation intent
/// (the target screen mounted) without awaiting the load to finish.
///
/// Mounted is not the same as settled: the push transition is still running
/// when this returns, so the new screen is still sliding in. Anything that
/// depends on a widget's final position — [WidgetTester.pageBack], any tap on
/// the new app bar — needs [pumpUntil] on the route animation afterwards.
/// Throws [StateError] if [finder] never matches within [timeout].
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 100),
}) => pumpUntil(
  tester,
  () => finder.evaluate().isNotEmpty,
  description: '$finder found',
  timeout: timeout,
  step: step,
);

/// Pumps frames until [finder] matches no widgets, then returns.
///
/// The counterpart to [pumpUntilFound] for *leaving* a screen that owns an
/// indeterminate spinner. Waiting for the destination to appear is not enough:
/// the route being popped stays mounted (its spinner keeps scheduling frames)
/// throughout the pop transition, and the route beneath it is on-stage the whole
/// time, so a "found" wait returns before the spinner is disposed and a later
/// [WidgetTester.pumpAndSettle] still hangs. Waiting for the spinner's screen to
/// be *removed* is what releases the frame scheduler.
///
/// Throws [StateError] if [finder] still matches after [timeout].
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
  Duration step = const Duration(milliseconds: 100),
}) => pumpUntil(
  tester,
  () => finder.evaluate().isEmpty,
  description: '$finder gone',
  timeout: timeout,
  step: step,
);
