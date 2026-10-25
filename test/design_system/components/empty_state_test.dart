import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/carina_test_app.dart';

void main() {
  group('CarinaEmptyState', () {
    testWidgets('renders the required title only by default', (tester) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaEmptyState(title: 'Empty'),
      );

      expect(find.text('Empty'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('renders the optional icon and description', (tester) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaEmptyState(
          icon: Icons.menu_book,
          title: 'No items',
          description: 'Import a file to get started.',
        ),
      );

      expect(find.byIcon(Icons.menu_book), findsOneWidget);
      expect(find.text('No items'), findsOneWidget);
      expect(find.text('Import a file to get started.'), findsOneWidget);
    });

    testWidgets('renders the action button only with label and callback', (
      tester,
    ) async {
      var tapped = 0;
      await pumpCarinaApp(
        tester,
        child: CarinaEmptyState(
          title: 'Nothing here',
          actionLabel: 'Retry',
          onAction: () => tapped++,
        ),
      );

      expect(find.byType(TextButton), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(tapped, 1);
    });

    testWidgets('renders no action button when the callback is missing', (
      tester,
    ) async {
      await pumpCarinaApp(
        tester,
        child: const CarinaEmptyState(
          title: 'Nothing here',
          actionLabel: 'Retry',
        ),
      );

      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('announceTitle makes the title a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCarinaApp(
        tester,
        child: const CarinaEmptyState(
          title: 'Request failed',
          announceTitle: true,
        ),
      );

      expect(
        tester.getSemantics(find.text('Request failed')),
        matchesSemantics(label: 'Request failed', isLiveRegion: true),
      );
      handle.dispose();
    });
  });
}
