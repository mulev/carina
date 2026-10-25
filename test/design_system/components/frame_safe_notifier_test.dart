import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bare notifier carrying the mixin — the only way to drive the
/// scheduler-phase branch with no toast anywhere in the tree.
class _Probe extends ChangeNotifier with CarinaFrameSafeNotifier {
  void publish() => notifyListeners();
}

/// Publishes from `dispose`, which is where both of carina's writers publish:
/// the dock's zero when a docked bar unmounts, the stack's removal when a
/// toast disposes. `dispose` runs inside `BuildOwner.lockState`, where a
/// listener cannot rebuild.
class _PublishesOnDispose extends StatefulWidget {
  const _PublishesOnDispose({required this.probe, this.afterPublish});

  final _Probe probe;
  final VoidCallback? afterPublish;

  @override
  State<_PublishesOnDispose> createState() => _PublishesOnDisposeState();
}

class _PublishesOnDisposeState extends State<_PublishesOnDispose> {
  @override
  void dispose() {
    widget.probe.publish();
    widget.afterPublish?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a write outside a frame notifies in the same turn', () {
    final probe = _Probe();
    addTearDown(probe.dispose);
    SchedulerPhase? phase;
    probe
      ..addListener(() => phase = SchedulerBinding.instance.schedulerPhase)
      ..publish();

    expect(phase, SchedulerPhase.idle);
  });

  testWidgets('a write from dispose is dispatched after the frame', (
    tester,
  ) async {
    final probe = _Probe();
    addTearDown(probe.dispose);
    SchedulerPhase? phase;
    var calls = 0;
    probe.addListener(() {
      calls++;
      phase = SchedulerBinding.instance.schedulerPhase;
    });

    await tester.pumpWidget(_PublishesOnDispose(probe: probe));
    await tester.pumpWidget(const SizedBox.shrink());

    // Deferred, not dropped: the dispatch lands at the end of the unmounting
    // frame instead of inside it.
    expect(calls, 1);
    expect(phase, SchedulerPhase.postFrameCallbacks);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a listener removed before the deferred dispatch is skipped', (
    tester,
  ) async {
    final probe = _Probe();
    addTearDown(probe.dispose);
    var calls = 0;
    void listener() => calls++;
    probe.addListener(listener);

    await tester.pumpWidget(
      _PublishesOnDispose(
        probe: probe,
        afterPublish: () => probe.removeListener(listener),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // `super.notifyListeners()` reads the list as it stands when it runs, so a
    // listener disposed in the same unmount is never called.
    expect(calls, 0);
  });
}
