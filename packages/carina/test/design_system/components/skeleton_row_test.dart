import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaSkeletonRow', () {
    Future<void> pumpRow(WidgetTester tester) => pumpCarinaApp(
      tester,
      child: const SingleChildScrollView(child: CarinaSkeletonRow()),
    );

    testWidgets('renders without errors', (tester) async {
      await pumpRow(tester);

      expect(find.byType(CarinaSkeletonRow), findsOneWidget);
    });

    testWidgets('shows a loading spinner', (tester) async {
      await pumpRow(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('lays a cover box beside the text placeholders', (
      tester,
    ) async {
      await pumpRow(tester);

      expect(
        find.descendant(
          of: find.byType(CarinaSkeletonRow),
          matching: find.byType(Row),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(CarinaSkeletonRow),
          matching: find.byType(CarinaLoadingIndicator),
        ),
        findsOneWidget,
      );
    });

    testWidgets('uses the md padding a real row uses', (tester) async {
      await pumpRow(tester);

      expect(
        find.descendant(
          of: find.byType(CarinaSkeletonRow),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Padding &&
                w.padding == const EdgeInsets.all(CarinaSpacing.md),
          ),
        ),
        findsOneWidget,
      );
    });
  });
}
