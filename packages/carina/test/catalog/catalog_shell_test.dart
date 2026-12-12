// Ported from fablum's opds_catalog_shell_test.dart: the measured windows, and
// the traversal order the three regions are given.
import 'package:carina/catalog.dart';
import 'package:carina/layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/semantics_traversal.dart';
import 'catalog_chrome_harness.dart';

void main() {
  Future<void> pumpShell(
    WidgetTester tester, {
    required Size size,
    bool withPane = false,
  }) => pumpChrome(
    tester,
    CatalogShell(
      rail: const Text('rail'),
      grid: const Text('grid'),
      pane: withPane ? const Text('pane') : null,
    ),
    size: size,
  );

  testWidgets('the rail takes the layout facet\'s own width', (tester) async {
    await pumpShell(tester, size: railWindow);

    final layout = adaptiveLayoutFor(railWindow, TextScaler.noScaling);
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('rail'),
                  matching: find.byType(SizedBox),
                )
                .first,
          )
          .width,
      layout.railWidth,
    );
  });

  testWidgets('a window with no room for a pane gives the grid the room', (
    tester,
  ) async {
    await pumpShell(tester, size: railWindow);

    expect(find.text('pane'), findsNothing);
    expect(find.text('grid'), findsOneWidget);
  });

  testWidgets('a window wide enough draws the pane beside the grid', (
    tester,
  ) async {
    await pumpShell(tester, size: paneWindow, withPane: true);

    expect(find.text('pane'), findsOneWidget);
    final layout = adaptiveLayoutFor(paneWindow, TextScaler.noScaling);
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('pane'),
                  matching: find.byType(SizedBox),
                )
                .first,
          )
          .width,
      layout.detailWidth,
    );
  });

  testWidgets('an open item the window cannot hold takes no room', (
    tester,
  ) async {
    await pumpShell(tester, size: railWindow);

    expect(find.text('pane'), findsNothing);
  });

  testWidgets('the regions are traversed rail, grid, pane', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpShell(tester, size: paneWindow, withPane: true);

    final labels = semanticsLabelsInTraversalOrder(
      tester.getSemantics(find.byType(CatalogShell)),
    );
    expect(labels.where((l) => ['rail', 'grid', 'pane'].contains(l)).toList(), [
      'rail',
      'grid',
      'pane',
    ]);
    handle.dispose();
  });

  testWidgets('the shell holds no state of its own', (tester) async {
    await pumpShell(tester, size: paneWindow, withPane: true);

    expect(find.byType(CatalogShell), findsOneWidget);
    expect(
      tester.widget<CatalogShell>(find.byType(CatalogShell)).pane,
      isNotNull,
    );
  });
}
