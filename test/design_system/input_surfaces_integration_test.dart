import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// One screen composing every component this phase ships, so the facet is
/// exercised the way an app composes it: one import, no prefix, no `show`.
class _InputSurfacesScreen extends StatefulWidget {
  const _InputSurfacesScreen();

  @override
  State<_InputSurfacesScreen> createState() => _InputSurfacesScreenState();
}

class _InputSurfacesScreenState extends State<_InputSurfacesScreen> {
  bool _searchActive = false;
  bool _syncOnOpen = false;
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: CarinaAppBar.withSearch(
      title: 'Items',
      isSearchActive: _searchActive,
      onSearchChanged: (value) => setState(() => _query = value),
      onSearchToggle: () => setState(() => _searchActive = !_searchActive),
    ),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('query: $_query'),
        const CarinaChip(label: 'EN', icon: Icons.menu_book),
        CarinaSettingSwitchRow(
          title: 'Sync on open',
          subtitle: 'Checks the shelf each time',
          value: _syncOnOpen,
          onChanged: (value) => setState(() => _syncOnOpen = value),
        ),
        CarinaButton.primary(
          label: 'Open sheet',
          onPressed: () => CarinaBottomSheet.show<void>(
            context: context,
            builder: (scrollController) => CarinaBottomSheet(
              title: 'Sheet',
              trailing: const CarinaChip(label: '3'),
              content: ListView(
                controller: scrollController,
                children: const [CarinaTextField(hintText: 'Note')],
              ),
            ),
          ),
        ),
        CarinaButton.secondary(
          label: 'Open dialog',
          onPressed: () => CarinaDialog.show<void>(
            context: context,
            title: 'Remove item',
            content: const Text('This cannot be undone.'),
            actions: [
              CarinaButton.text(
                label: 'Close',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('the composed screen mounts under the $brightness theme', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.dark
              ? CarinaTheme.dark()
              : CarinaTheme.light(),
          home: const _InputSurfacesScreen(),
        ),
      );

      // Every component resolved the CarinaColorScheme extension, which is
      // what a missing ThemeExtension lookup would have thrown on.
      expect(
        tester.element(find.byType(CarinaChip)).carinaColors,
        brightness == Brightness.dark
            ? CarinaColorScheme.dark
            : CarinaColorScheme.light,
      );
      expect(find.byType(CarinaAppBar), findsOneWidget);
      expect(find.byType(CarinaSettingSwitchRow), findsOneWidget);

      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaSearchField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'dune');
      await tester.pumpAndSettle();
      expect(find.text('query: dune'), findsOneWidget);

      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaBottomSheet), findsOneWidget);
      expect(find.byType(CarinaTextField), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaBottomSheet), findsNothing);

      await tester.tap(find.text('Open dialog'));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaDialog), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(CarinaDialog), findsNothing);

      expect(tester.takeException(), isNull);
    });
  }
}
