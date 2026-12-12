// One host, resized across both thresholds in both directions, with nothing
// remounted in between: the Android freeform drag and the Stage Manager
// resize, not a rotation and not a new route.
import 'package:carina/layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';
import '../helpers/pinned_window.dart';

/// Reads [AdaptiveLayout.of] on every build and reports what it saw.
class _ResizeHost extends StatefulWidget {
  const _ResizeHost({
    required this.controller,
    required this.onMount,
    required this.onLayout,
  });

  final ScrollController controller;
  final VoidCallback onMount;
  final void Function(AdaptiveLayout layout) onLayout;

  @override
  State<_ResizeHost> createState() => _ResizeHostState();
}

class _ResizeHostState extends State<_ResizeHost> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) {
    final layout = AdaptiveLayout.of(context);
    widget.onLayout(layout);
    return GridView.builder(
      controller: widget.controller,
      gridDelegate: tileGridDelegate(layout.gridWidth, tileExtent: (_) => 200),
      itemCount: 200,
      itemBuilder: (_, index) => Text('$index'),
    );
  }
}

void main() {
  const window = Size(400, 900);

  /// The five windows the host is dragged through, in order.
  const widths = [400.0, 800.0, 1300.0, 800.0, 400.0];

  testWidgets('a window dragged across both thresholds reflows in place', (
    tester,
  ) async {
    var mounts = 0;
    late AdaptiveLayout seen;
    final controller = ScrollController();
    addTearDown(controller.dispose);

    pinWindow(window);
    await pumpCarinaApp(
      tester,
      child: _ResizeHost(
        controller: controller,
        onMount: () => mounts++,
        onLayout: (layout) => seen = layout,
      ),
    );

    controller.jumpTo(100);
    await tester.pump();

    for (final width in widths) {
      pinWindow(Size(width, window.height));
      await tester.pump();

      final expected = adaptiveLayoutFor(
        Size(width, window.height),
        TextScaler.noScaling,
      );
      expect(seen.kind, expected.kind, reason: 'at $width points');
      expect(seen.railWidth, expected.railWidth, reason: 'at $width points');
      expect(seen.detailWidth, expected.detailWidth, reason: 'at $width');
      expect(seen.gridWidth, expected.gridWidth, reason: 'at $width points');
      expect(controller.offset, 100, reason: 'scrolled away at $width points');
      expect(mounts, 1, reason: 'remounted at $width points');
    }

    // The bands the drag actually visited, so a rule that stopped reflowing
    // halfway would not pass by holding one kind throughout.
    expect(seen.kind, AdaptiveLayoutKind.single);
  });

  testWidgets('the orientation lock sends one call per band crossing', (
    tester,
  ) async {
    final log = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            log.add(call);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final controller = ScrollController();
    addTearDown(controller.dispose);

    pinWindow(window);
    await pumpCarinaApp(
      tester,
      child: _ResizeHost(
        controller: controller,
        onMount: () {},
        onLayout: (_) {},
      ),
    );

    final lock = await WindowOrientationLock.install();
    addTearDown(() => WidgetsBinding.instance.removeObserver(lock));
    expect(log, hasLength(1), reason: 'the window it was installed in');

    for (final width in widths) {
      pinWindow(Size(width, window.height));
      await tester.pump();
    }

    // 400 -> 800 crosses into free rotation, 1300 and the way back to 800 stay
    // there, and 800 -> 400 crosses back: two crossings after the install.
    expect(log, hasLength(3));
    expect(log.last.arguments, equals(['DeviceOrientation.portraitUp']));
  });
}
