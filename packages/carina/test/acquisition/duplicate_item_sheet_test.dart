// Ported from fablum's `duplicate_book_sheet_test.dart`, all 13 cases. The
// two `existingIsBetter` cases assert against `bodyOverride`: the flag was
// driven by an EPUB package-version comparison only fablum can make, so what
// ports is the slot, not the rule that filled it. The three `resolve` cases
// at the end are new — the glue they cover was buried inside the donor's
// `BookImportWorkflow`, under paywall and toast code.
import 'package:carina/acquisition.dart';
import 'package:carina/design_system.dart';
import 'package:carina/items.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_item.dart';
import 'stub_acquisition.dart';

/// Pumps a themed app holding one button, whose element the `resolve` cases
/// use as the context they show the sheet from.
Future<void> pumpSheetOpener(WidgetTester tester) => tester.pumpWidget(
  MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: ElevatedButton(onPressed: () {}, child: const Text('open')),
    ),
  ),
);

void main() {
  Future<void> openSheet(
    WidgetTester tester, {
    String existingTitle = 'My Item',
    DuplicateConfidence confidence = DuplicateConfidence.definitive,
    String? bodyOverride,
    VoidCallback? onOpenExisting,
    Future<void> Function()? onAddAnyway,
    Future<void> Function()? onCancel,
  }) async {
    late BuildContext sheetContext;
    await tester.pumpWidget(
      MaterialApp(
        theme: CarinaTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              sheetContext = context;
              return ElevatedButton(
                onPressed: () => DuplicateItemSheet.show(
                  context: sheetContext,
                  existingTitle: existingTitle,
                  onOpenExisting: onOpenExisting ?? () {},
                  onAddAnyway: onAddAnyway ?? () async {},
                  onCancel: onCancel ?? () async {},
                  confidence: confidence,
                  bodyOverride: bodyOverride,
                ),
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  group('DuplicateItemSheet', () {
    testWidgets('renders the sheet title', (tester) async {
      await openSheet(tester);

      expect(find.text('Already in your collection'), findsOneWidget);
    });

    testWidgets('names the existing item on the open action', (tester) async {
      await openSheet(tester, existingTitle: 'Pride and Prejudice');

      expect(find.text('Open "Pride and Prejudice"'), findsOneWidget);
    });

    testWidgets('renders the add-anyway action', (tester) async {
      await openSheet(tester);

      expect(find.text('Add anyway'), findsOneWidget);
    });

    testWidgets('opening the existing item closes the sheet', (tester) async {
      var opened = false;
      await openSheet(
        tester,
        existingTitle: 'Old Item',
        onOpenExisting: () => opened = true,
      );

      await tester.tap(find.text('Open "Old Item"'));
      await tester.pumpAndSettle();

      expect(opened, isTrue);
      expect(find.text('Already in your collection'), findsNothing);
    });

    testWidgets('adding anyway closes the sheet', (tester) async {
      var added = 0;
      await openSheet(tester, onAddAnyway: () async => added++);

      await tester.tap(find.text('Add anyway'));
      await tester.pumpAndSettle();

      expect(added, 1);
      expect(find.text('Already in your collection'), findsNothing);
    });

    testWidgets('dismissing the sheet cancels', (tester) async {
      var cancelled = false;
      await openSheet(tester, onCancel: () async => cancelled = true);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(cancelled, isTrue);
    });

    testWidgets('shows the certain body by default', (tester) async {
      await openSheet(tester);

      expect(
        find.text('This item matches one already in your collection.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the high-confidence body', (tester) async {
      await openSheet(tester, confidence: DuplicateConfidence.high);

      expect(
        find.text('This item is already in your collection.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the low-confidence body', (tester) async {
      await openSheet(tester, confidence: DuplicateConfidence.low);

      expect(
        find.text('This item may already be in your collection.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the certain body when asked for it', (tester) async {
      await openSheet(tester, confidence: DuplicateConfidence.definitive);

      expect(
        find.text('This item matches one already in your collection.'),
        findsOneWidget,
      );
    });

    testWidgets('an override replaces the confidence sentence', (tester) async {
      await openSheet(
        tester,
        confidence: DuplicateConfidence.high,
        bodyOverride: 'You already have this one in a better format.',
      );

      expect(
        find.text('You already have this one in a better format.'),
        findsOneWidget,
      );
      expect(
        find.text('This item is already in your collection.'),
        findsNothing,
      );
    });

    testWidgets('an override keeps both actions', (tester) async {
      await openSheet(
        tester,
        bodyOverride: 'You already have this one in a better format.',
      );

      expect(find.text('Add anyway'), findsOneWidget);
      expect(find.textContaining('My Item'), findsOneWidget);
    });

    testWidgets('reserves the bottom system inset', (tester) async {
      const inset = 48.0;
      await tester.pumpWidget(
        MaterialApp(
          theme: CarinaTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(
              padding: EdgeInsets.only(bottom: inset),
              viewPadding: EdgeInsets.only(bottom: inset),
            ),
            child: Scaffold(body: _BareSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      final padding = scrollView.padding!.resolve(TextDirection.ltr);

      expect(padding.bottom, CarinaSpacing.lg + inset);
      expect(padding.top, CarinaSpacing.lg);
    });
  });

  group('DuplicateItemSheet.resolve', () {
    late StubPipeline pipeline;
    late ItemImportDuplicate<TestItem> duplicate;

    setUp(() {
      pipeline = StubPipeline();
      duplicate = ItemImportDuplicate(
        existingItem: testItem(id: 'existing', title: 'Old Item'),
        copiedFilePath: 'items/1_item.epub',
      );
    });

    /// Puts the sheet up through `resolve`, runs [act] on it, and reports
    /// what `resolve` returned alongside whether the open hook fired.
    Future<({ItemImportResult<TestItem>? outcome, bool opened})> resolveWith(
      WidgetTester tester,
      Future<void> Function() act,
    ) async {
      var opened = false;
      await pumpSheetOpener(tester);
      final pending = DuplicateItemSheet.resolve<TestItem>(
        tester.element(find.byType(ElevatedButton)),
        duplicate: duplicate,
        pipeline: pipeline,
        onOpenExisting: () => opened = true,
      );
      await tester.pumpAndSettle();
      await act();
      return (outcome: await pending, opened: opened);
    }

    testWidgets('opening the existing item reports the duplicate back', (
      tester,
    ) async {
      final resolved = await resolveWith(tester, () async {
        await tester.tap(find.text('Open "Old Item"'));
        await tester.pumpAndSettle();
      });

      expect(resolved.outcome, same(duplicate));
      expect(resolved.opened, isTrue);
      expect(pipeline.finalized, isEmpty);
      expect(pipeline.cancelled, isEmpty);
    });

    testWidgets('adding anyway finalizes the pending import', (tester) async {
      pipeline.finalizeResult = ItemImportSuccess(testItem(id: 'kept'));

      final resolved = await resolveWith(tester, () async {
        await tester.tap(find.text('Add anyway'));
        await tester.pumpAndSettle();
      });

      expect(resolved.outcome, isA<ItemImportSuccess<TestItem>>());
      expect(pipeline.finalized, [duplicate]);
      expect(pipeline.cancelled, isEmpty);
    });

    testWidgets('dismissing deletes the pending copy', (tester) async {
      final resolved = await resolveWith(tester, () async {
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      });

      expect(resolved.outcome, isNull);
      expect(resolved.opened, isFalse);
      expect(pipeline.cancelled, [duplicate]);
    });
  });
}

/// The sheet with no route around it, for the padding case.
class _BareSheet extends StatelessWidget {
  const _BareSheet();

  @override
  Widget build(BuildContext context) => DuplicateItemSheet(
    existingTitle: 'Item',
    onOpenExisting: () {},
    onAddAnyway: () async {},
    onCancel: () async {},
  );
}
