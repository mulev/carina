import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Publishes from `dispose`, which is what a docked bar does when it unmounts.
/// `dispose` runs inside `BuildOwner.lockState`, where `setState` is
/// forbidden, so a listener that rebuilds cannot react on the spot.
class _ZeroesDockOnDispose extends StatefulWidget {
  const _ZeroesDockOnDispose();

  @override
  State<_ZeroesDockOnDispose> createState() => _ZeroesDockOnDisposeState();
}

class _ZeroesDockOnDisposeState extends State<_ZeroesDockOnDispose> {
  @override
  void dispose() {
    CarinaBottomDock.instance.value = 0;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox(height: 66);
}

void main() {
  group('CarinaBottomDock', () {
    // Singleton: every case that writes it resets it, or the value leaks into
    // the next test in this file.
    tearDown(() => CarinaBottomDock.instance.value = 0);

    test('defaults to 0', () {
      expect(CarinaBottomDock.instance.value, 0);
    });

    test('notifies listeners on change', () {
      final received = <double>[];
      void listener() => received.add(CarinaBottomDock.instance.value);
      CarinaBottomDock.instance.addListener(listener);
      addTearDown(() => CarinaBottomDock.instance.removeListener(listener));

      CarinaBottomDock.instance.value = 66;

      expect(received, [66]);
    });

    test('does not notify when set to the same value', () {
      CarinaBottomDock.instance.value = 66;
      var calls = 0;
      void listener() => calls++;
      CarinaBottomDock.instance.addListener(listener);
      addTearDown(() => CarinaBottomDock.instance.removeListener(listener));

      CarinaBottomDock.instance.value = 66;

      // A docked bar republishes its height on every rebuild; without this
      // dedupe every tick would rebuild every live toast.
      expect(calls, 0);
    });

    testWidgets('a value published from dispose still rebuilds a listener', (
      tester,
    ) async {
      CarinaBottomDock.instance.value = 66;

      Widget tree({required bool docked}) => MaterialApp(
        home: Column(
          children: [
            ValueListenableBuilder<double>(
              valueListenable: CarinaBottomDock.instance,
              builder: (context, dock, _) => Text('dock $dock'),
            ),
            if (docked) const _ZeroesDockOnDispose(),
          ],
        ),
      );

      await tester.pumpWidget(tree(docked: true));
      expect(find.text('dock 66.0'), findsOneWidget);

      // The writer leaves the tree and publishes 0 mid-unmount.
      await tester.pumpWidget(tree(docked: false));
      // One more frame: the notification lands and the listener rebuilds.
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('dock 0.0'), findsOneWidget);
    });
  });

  group('CarinaToastController', () {
    tearDown(() => CarinaToastController.instance.value = 0);

    test('starts at 0', () {
      expect(CarinaToastController.instance.value, 0);
    });

    test('value updates and notifies listeners', () {
      var received = -1.0;
      void listener() => received = CarinaToastController.instance.value;
      CarinaToastController.instance
        ..addListener(listener)
        ..value = 52;

      expect(received, 52);

      CarinaToastController.instance
        ..removeListener(listener)
        ..value = 0;
    });
  });

  group('CarinaToastStack', () {
    tearDown(() => CarinaToastController.instance.value = 0);

    test('the first entry sits one large gap above the base inset', () {
      final stack = CarinaToastStack.instance;
      final id = stack.register();
      addTearDown(() => stack.remove(id));

      expect(stack.bottomOffsetFor(id, 34), 34 + CarinaSpacing.lg);
    });

    test('a later entry clears the earlier one by its height plus a gap', () {
      final stack = CarinaToastStack.instance;
      final first = stack.register();
      final second = stack.register();
      addTearDown(() {
        stack
          ..remove(first)
          ..remove(second);
      });
      stack.updateHeight(first, 52);

      expect(stack.bottomOffsetFor(first, 0), CarinaSpacing.lg);
      expect(
        stack.bottomOffsetFor(second, 0),
        CarinaSpacing.lg + 52 + CarinaSpacing.sm,
      );
    });

    test('the controller carries the heights, the gaps and the outer gap', () {
      final stack = CarinaToastStack.instance;
      final first = stack.register();
      final second = stack.register();
      stack
        ..updateHeight(first, 52)
        ..updateHeight(second, 48);

      expect(
        CarinaToastController.instance.value,
        52 + 48 + CarinaSpacing.sm + CarinaSpacing.lg,
      );

      stack.remove(first);
      expect(CarinaToastController.instance.value, 48 + CarinaSpacing.lg);

      stack.remove(second);
      expect(CarinaToastController.instance.value, 0);
    });

    test('removing one entry twice notifies once', () {
      final stack = CarinaToastStack.instance;
      final id = stack.register();
      stack.updateHeight(id, 52);
      var calls = 0;
      void listener() => calls++;
      stack.addListener(listener);
      addTearDown(() => stack.removeListener(listener));

      stack
        ..remove(id)
        ..remove(id);

      // `dispose` runs after `_dismiss` has already removed the entry; the
      // second call must not notify a second time.
      expect(calls, 1);
    });
  });
}
