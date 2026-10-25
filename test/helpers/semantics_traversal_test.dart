import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'semantics_traversal.dart';

const _rootKey = Key('root');
const _middleKey = Key('middle');

void main() {
  testWidgets('returns the parent label first, then its children', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Semantics(
          key: _rootKey,
          container: true,
          explicitChildNodes: true,
          label: 'root',
          child: Column(
            children: [
              Semantics(
                container: true,
                label: 'first',
                child: const SizedBox(width: 10, height: 10),
              ),
              Semantics(
                container: true,
                label: 'second',
                child: const SizedBox(width: 10, height: 10),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byKey(_rootKey)),
      ),
      ['root', 'first', 'second'],
    );
    handle.dispose();
  });

  testWidgets('skips an empty label but still visits its children', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Semantics(
          key: _rootKey,
          container: true,
          explicitChildNodes: true,
          label: 'root',
          child: Semantics(
            key: _middleKey,
            container: true,
            explicitChildNodes: true,
            child: Semantics(
              container: true,
              label: 'leaf',
              child: const SizedBox(width: 10, height: 10),
            ),
          ),
        ),
      ),
    );

    // Without this the case would pass vacuously if the unlabelled node were
    // folded away rather than skipped by the helper.
    expect(tester.getSemantics(find.byKey(_middleKey)).label, isEmpty);
    expect(
      semanticsLabelsInTraversalOrder(
        tester.getSemantics(find.byKey(_rootKey)),
      ),
      ['root', 'leaf'],
    );
    handle.dispose();
  });

  testWidgets('returns traversal order, not the order children are painted', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      MaterialApp(
        home: Semantics(
          key: _rootKey,
          container: true,
          explicitChildNodes: true,
          label: 'root',
          child: Stack(
            children: [
              Positioned(
                top: 200,
                left: 0,
                child: Semantics(
                  container: true,
                  label: 'lower',
                  child: const SizedBox(width: 100, height: 20),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Semantics(
                  container: true,
                  label: 'upper',
                  child: const SizedBox(width: 100, height: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final root = tester.getSemantics(find.byKey(_rootKey));

    // The case only proves something while the two orders disagree.
    expect(
      root
          .debugListChildrenInOrder(DebugSemanticsDumpOrder.inverseHitTest)
          .map((node) => node.label),
      ['lower', 'upper'],
    );
    expect(semanticsLabelsInTraversalOrder(root), ['root', 'upper', 'lower']);
    handle.dispose();
  });
}
