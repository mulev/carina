import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_until.dart';

void main() {
  testWidgets('pumpUntilFound returns once the target widget appears', (
    tester,
  ) async {
    await tester.pumpWidget(const _DelayedTarget());

    // Target is not mounted on the first frame.
    expect(find.text('target'), findsNothing);

    await pumpUntilFound(tester, find.text('target'));

    expect(find.text('target'), findsOneWidget);
  });

  testWidgets('pumpUntilFound throws StateError when target never appears', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SizedBox())),
    );

    Object? caught;
    try {
      await pumpUntilFound(
        tester,
        find.text('never'),
        timeout: const Duration(milliseconds: 200),
      );
    } on Object catch (error) {
      caught = error;
    }

    expect(caught, isA<StateError>());
  });

  testWidgets('pumpUntilGone returns once the target widget is removed', (
    tester,
  ) async {
    await tester.pumpWidget(const _DisappearingTarget());

    // Target is mounted on the first frame.
    expect(find.text('target'), findsOneWidget);

    await pumpUntilGone(tester, find.text('target'));

    expect(find.text('target'), findsNothing);
  });

  testWidgets('pumpUntilGone throws StateError when target never leaves', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('stays'))),
    );

    Object? caught;
    try {
      await pumpUntilGone(
        tester,
        find.text('stays'),
        timeout: const Duration(milliseconds: 200),
      );
    } on Object catch (error) {
      caught = error;
    }

    expect(caught, isA<StateError>());
  });
}

/// Mounts a target [Text] only after an async gap, mimicking a screen that
/// finishes loading some frames after it is pushed.
class _DelayedTarget extends StatefulWidget {
  const _DelayedTarget();

  @override
  State<_DelayedTarget> createState() => _DelayedTargetState();
}

class _DelayedTargetState extends State<_DelayedTarget> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(body: _show ? const Text('target') : const SizedBox()),
  );
}

/// Mounts a target [Text] on the first frame, then removes it after an async
/// gap, mimicking a screen (and its spinner) being popped off the tree.
class _DisappearingTarget extends StatefulWidget {
  const _DisappearingTarget();

  @override
  State<_DisappearingTarget> createState() => _DisappearingTargetState();
}

class _DisappearingTargetState extends State<_DisappearingTarget> {
  bool _show = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _show = false);
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(body: _show ? const Text('target') : const SizedBox()),
  );
}
