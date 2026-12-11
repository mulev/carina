// The platform orientation lock, re-applied from the window as it is now.
// Reading the window once before `runApp` left a foldable that launched folded
// portrait-locked for the whole session; these cases pin the fix.
import 'package:carina/layout.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pinned_window.dart';

void main() {
  late List<MethodCall> log;

  setUp(() {
    log = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            log.add(call);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  List<dynamic> argsOf(MethodCall call) => call.arguments as List<dynamic>;

  /// Installs the lock for the window as it is now, and takes it off again
  /// when the test ends so no observer outlives its binding.
  Future<WindowOrientationLock> install() async {
    final lock = await WindowOrientationLock.install();
    addTearDown(() => WidgetsBinding.instance.removeObserver(lock));
    return lock;
  }

  group('allowedOrientationsFor', () {
    test('a phone window may only stand up', () {
      expect(allowedOrientationsFor(const Size(390, 844)), [
        DeviceOrientation.portraitUp,
      ]);
    });

    test('a tablet window may turn any way', () {
      expect(allowedOrientationsFor(const Size(800, 1280)), hasLength(4));
    });

    test('the threshold moves with the breakpoints', () {
      expect(
        allowedOrientationsFor(
          const Size(600, 900),
          breakpoints: const CarinaBreakpoints(tabletShortestSide: 700),
        ),
        [DeviceOrientation.portraitUp],
      );
    });
  });

  testWidgets('a phone window locks portrait and sends nothing else', (
    tester,
  ) async {
    pinWindow(const Size(390, 844));

    await install();

    expect(log, hasLength(1));
    expect(argsOf(log.single), equals(['DeviceOrientation.portraitUp']));
  });

  testWidgets('a foldable that opens stops being portrait-locked', (
    tester,
  ) async {
    pinWindow(const Size(390, 844));
    final lock = await install();
    log.clear();

    pinWindow(const Size(800, 1280));
    lock.didChangeMetrics();
    await tester.pump();

    expect(log, hasLength(1));
    expect(
      argsOf(log.single),
      containsAll([
        'DeviceOrientation.portraitUp',
        'DeviceOrientation.portraitDown',
        'DeviceOrientation.landscapeLeft',
        'DeviceOrientation.landscapeRight',
      ]),
    );
  });

  testWidgets('folding back locks portrait again', (tester) async {
    pinWindow(const Size(800, 1280));
    final lock = await install();
    log.clear();

    pinWindow(const Size(390, 844));
    lock.didChangeMetrics();
    await tester.pump();

    expect(log, hasLength(1));
    expect(argsOf(log.single), equals(['DeviceOrientation.portraitUp']));
  });

  testWidgets('a metrics change that moves nothing sends no call', (
    tester,
  ) async {
    pinWindow(const Size(390, 844));
    final lock = await install();
    log.clear();

    // A keyboard inset is a metrics change the lock has no answer for.
    lock
      ..didChangeMetrics()
      ..didChangeMetrics();
    await tester.pump();

    expect(log, isEmpty);
  });
}
