import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'fake_path_provider.dart';
import 'pinned_window.dart';
import 'pump_until.dart';
import 'semantics_traversal.dart';

const _rootKey = Key('isolation-root');
const _targetKey = Key('isolation-target');

void main() {
  // Captured while main() builds the suite, before any test has run.
  final originalPathProvider = PathProviderPlatform.instance;

  testWidgets('the four helpers compose in one widget test', (tester) async {
    final handle = tester.ensureSemantics();

    pinWindow(const Size(1024, 768));
    installFakePathProvider('/isolation/docs');

    await tester.pumpWidget(const _DelayedLabel());
    expect(find.byKey(_targetKey), findsNothing);

    await pumpUntilFound(tester, find.byKey(_targetKey));

    expect(
      semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byKey(_rootKey)),
      ),
      ['surface', 'ready'],
    );
    expect(
      await PathProviderPlatform.instance.getApplicationDocumentsPath(),
      '/isolation/docs',
    );
    expect(tester.view.physicalSize, const Size(1024, 768));
    handle.dispose();
  });

  testWidgets('nothing installed from a test body leaks into the next', (
    tester,
  ) async {
    expect(PathProviderPlatform.instance, same(originalPathProvider));
    expect(
      tester.view.physicalSize / tester.view.devicePixelRatio,
      const Size(800, 600),
    );
  });

  group('installed from setUp', () {
    setUp(() {
      pinWindow(const Size(320, 480), devicePixelRatio: 2);
      installFakePathProvider('/setup/docs');
    });

    testWidgets('both helpers are live inside the case', (tester) async {
      expect(tester.view.physicalSize, const Size(640, 960));
      expect(
        await PathProviderPlatform.instance.getApplicationDocumentsPath(),
        '/setup/docs',
      );
    });
  });

  testWidgets('nothing installed from setUp leaks into the next test', (
    tester,
  ) async {
    expect(PathProviderPlatform.instance, same(originalPathProvider));
    expect(
      tester.view.physicalSize / tester.view.devicePixelRatio,
      const Size(800, 600),
    );
  });
}

/// Reveals a labelled target only after an async gap, so the composition case
/// has something [pumpUntilFound] must actually wait for.
class _DelayedLabel extends StatefulWidget {
  const _DelayedLabel();

  @override
  State<_DelayedLabel> createState() => _DelayedLabelState();
}

class _DelayedLabelState extends State<_DelayedLabel> {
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
    home: Semantics(
      key: _rootKey,
      container: true,
      explicitChildNodes: true,
      label: 'surface',
      child: _show
          ? Semantics(
              key: _targetKey,
              container: true,
              label: 'ready',
              child: const SizedBox(width: 10, height: 10),
            )
          : const SizedBox.shrink(),
    ),
  );
}
