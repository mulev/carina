// Written against the contract rather than ported: fablum has no
// renderer-agnostic navigator, because its reader screen talks to flureadium
// types directly.
import 'package:carina/design_system.dart';
import 'package:carina/viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'viewer_test_doubles.dart';

void main() {
  late FakeViewerNavigator navigator;

  setUp(() => navigator = FakeViewerNavigator(unitCount: 11));
  tearDown(() => navigator.dispose());

  group('ViewerNavigator', () {
    test('positions is a broadcast stream both sides can listen to', () async {
      final chrome = <ViewerPosition>[];
      final app = <ViewerPosition>[];
      navigator.positions.listen(chrome.add);
      navigator.positions.listen(app.add);

      await navigator.goToNext();
      await Future<void>.delayed(Duration.zero);

      expect(chrome, hasLength(1));
      expect(app, hasLength(1));
      expect(chrome.single.unitIndex, 1);
      expect(app.single.unitIndex, 1);
    });

    test('position tracks the latest emission', () async {
      expect(navigator.position?.unitIndex, 0);

      await navigator.goToNext();
      await navigator.goToNext();

      expect(navigator.position?.unitIndex, 2);
      expect(navigator.position?.progress, closeTo(0.2, 0.0001));
    });

    test('goToUnit receives the index the caller passed, unmodified', () async {
      await navigator.goToUnit(7);

      expect(navigator.unitJumps, [7]);
      expect(navigator.position?.unitIndex, 7);
    });

    test('restore round-trips the token resumeToken produced', () async {
      await navigator.goToUnit(4);
      final token = navigator.resumeToken!;

      await navigator.goToUnit(0);
      await navigator.restore(token);

      expect(navigator.restored, [token]);
      expect(navigator.resumeToken, token);
    });

    test('a position carries no unit numbers when nothing paginates', () {
      const position = ViewerPosition(progress: 0.5);

      expect(position.unitIndex, isNull);
      expect(position.unitCount, isNull);
      expect(position.sectionLabel, isNull);
    });

    testWidgets('hasSections false leaves the section calls unmade across a '
        'full interaction', (tester) async {
      final sectionless = FakeViewerNavigator(
        unitCount: 10,
        hasSections: false,
      );
      addTearDown(sectionless.dispose);
      final renderer = StubRenderer();

      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: ViewerScaffold(
            navigator: sectionless,
            title: 'Item',
            renderer: renderer.build,
            onClose: () {},
          ),
        ),
      );
      renderer.reportTapAt(const Offset(200, 400));
      await tester.pump();
      await tester.pump();

      expect(find.byIcon(Icons.skip_previous), findsNothing);
      expect(find.byIcon(Icons.skip_next), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pump();

      expect(sectionless.nextCalls, 1);
      expect(sectionless.nextSectionCalls, 0);
      expect(sectionless.previousSectionCalls, 0);

      await tester.pump(const Duration(seconds: 5));
    });
  });
}
