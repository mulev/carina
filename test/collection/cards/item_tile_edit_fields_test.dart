import 'package:carina/collection.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ItemTileEditFields', () {
    Widget wrap(Widget child) => MaterialApp(
      theme: CarinaTheme.light(),
      home: Scaffold(body: SizedBox(width: 200, height: 100, child: child)),
    );

    testWidgets('renders title and subtitle text fields', (tester) async {
      await tester.pumpWidget(
        wrap(
          const ItemTileEditFields(title: 'Test Item', subtitle: 'Test Author'),
        ),
      );

      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Test Item'), findsOneWidget);
      expect(find.text('Test Author'), findsOneWidget);
    });

    testWidgets('calls onTitleChanged when title is edited', (tester) async {
      String? changedTitle;

      await tester.pumpWidget(
        wrap(
          ItemTileEditFields(
            title: 'Original',
            subtitle: 'Author',
            onTitleChanged: (value) => changedTitle = value,
          ),
        ),
      );

      final titleField = find.byType(TextField).first;
      await tester.tap(titleField);
      await tester.pump();

      await tester.enterText(titleField, 'New Title');
      expect(changedTitle, 'New Title');
    });

    testWidgets('calls onSubtitleChanged when subtitle is edited', (
      tester,
    ) async {
      String? changedSubtitle;

      await tester.pumpWidget(
        wrap(
          ItemTileEditFields(
            title: 'Title',
            subtitle: 'Original Author',
            onSubtitleChanged: (value) => changedSubtitle = value,
          ),
        ),
      );

      final subtitleField = find.byType(TextField).last;
      await tester.tap(subtitleField);
      await tester.pump();

      await tester.enterText(subtitleField, 'New Author');
      expect(changedSubtitle, 'New Author');
    });

    testWidgets('shows the caller\'s hint for an empty subtitle', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const ItemTileEditFields(
            title: 'Title',
            subtitle: '',
            subtitleHint: 'Add author',
          ),
        ),
      );

      expect(find.text('Add author'), findsOneWidget);
    });

    // Carina ships no hint word: this phase sits upstream of the l10n facet
    // and the donor's `bookAddAuthorHint` is the app's vocabulary.
    testWidgets('leaves the subtitle unhinted when no hint is given', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(const ItemTileEditFields(title: 'Title', subtitle: '')),
      );

      final subtitleField = tester.widget<TextField>(
        find.byType(TextField).last,
      );
      expect(subtitleField.decoration?.hintText, isNull);
    });

    testWidgets('updates text controllers when widget updates', (tester) async {
      await tester.pumpWidget(
        wrap(
          const ItemTileEditFields(title: 'Old Title', subtitle: 'Old Author'),
        ),
      );

      expect(find.text('Old Title'), findsOneWidget);
      expect(find.text('Old Author'), findsOneWidget);

      await tester.pumpWidget(
        wrap(
          const ItemTileEditFields(title: 'New Title', subtitle: 'New Author'),
        ),
      );

      expect(find.text('New Title'), findsOneWidget);
      expect(find.text('New Author'), findsOneWidget);
    });

    testWidgets('title field has correct font weight', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemTileEditFields(title: 'Title', subtitle: 'Author')),
      );

      final titleField = tester.widget<TextField>(find.byType(TextField).first);
      expect(titleField.style?.fontWeight, FontWeight.w600);
    });

    testWidgets('title field allows max 2 lines', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemTileEditFields(title: 'Title', subtitle: 'Author')),
      );

      final titleField = tester.widget<TextField>(find.byType(TextField).first);
      expect(titleField.maxLines, 2);
    });

    testWidgets('subtitle field allows max 1 line', (tester) async {
      await tester.pumpWidget(
        wrap(const ItemTileEditFields(title: 'Title', subtitle: 'Author')),
      );

      final subtitleField = tester.widget<TextField>(
        find.byType(TextField).last,
      );
      expect(subtitleField.maxLines, 1);
    });

    testWidgets('tapping outside title field unfocuses and notifies exit', (
      tester,
    ) async {
      var exitCount = 0;

      await tester.pumpWidget(
        wrap(
          ItemTileEditFields(
            title: 'Title',
            subtitle: 'Author',
            onFieldExited: () => exitCount++,
          ),
        ),
      );

      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);

      final titleField = tester.widget<TextField>(find.byType(TextField).first);
      titleField.onTapOutside?.call(
        const PointerDownEvent(position: Offset.zero),
      );
      await tester.pump();

      expect(exitCount, 1);
    });

    testWidgets('tapping outside subtitle field unfocuses and notifies exit', (
      tester,
    ) async {
      var exitCount = 0;

      await tester.pumpWidget(
        wrap(
          ItemTileEditFields(
            title: 'Title',
            subtitle: 'Author',
            onFieldExited: () => exitCount++,
          ),
        ),
      );

      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus, isNotNull);

      final subtitleField = tester.widget<TextField>(
        find.byType(TextField).last,
      );
      subtitleField.onTapOutside?.call(
        const PointerDownEvent(position: Offset.zero),
      );
      await tester.pump();

      expect(exitCount, 1);
    });
  });
}
