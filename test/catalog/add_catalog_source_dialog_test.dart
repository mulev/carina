// Ported from fablum's add_feed_dialog_test.dart. The donor's dialog listed
// the addresses the app ships; carina ships none, so what it collects is an
// address and what it answers with is a candidate the app keeps.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  Future<({Future<CatalogSourceCandidate?> result})> openDialog(
    WidgetTester tester, {
    required FakeCatalogSource source,
    bool Function(String address)? isAlreadySaved,
  }) async {
    late BuildContext context;
    await pumpChrome(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox.expand();
        },
      ),
    );
    final result = AddCatalogSourceDialog.show(
      context: context,
      source: source,
      isAlreadySaved: isAlreadySaved,
    );
    await tester.pumpAndSettle();
    return (result: result);
  }

  testWidgets('it collects an address and nothing else', (tester) async {
    await openDialog(tester, source: FakeCatalogSource());

    expect(find.text('Add Catalog'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('an address that answers comes back as a candidate', (
    tester,
  ) async {
    final source = FakeCatalogSource()
      ..feeds['https://source.test/front'] = catalogFeed(title: 'A source');
    final dialog = await openDialog(tester, source: source);

    await tester.enterText(find.byType(TextField), 'https://source.test/front');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    final candidate = await dialog.result;
    expect(candidate?.title, 'A source');
    expect(candidate?.address, 'https://source.test/front');
  });

  testWidgets('an address that answers nothing says so and stays open', (
    tester,
  ) async {
    final source = FakeCatalogSource()
      ..failures['https://nowhere.test/front'] = const CatalogNetworkError(
        'https://nowhere.test/front',
      );
    await openDialog(tester, source: source);

    await tester.enterText(
      find.byType(TextField),
      'https://nowhere.test/front',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('That address did not answer.'), findsOneWidget);
    expect(find.byType(AddCatalogSourceDialog), findsOneWidget);
  });

  testWidgets('an address the list already holds is refused without a fetch', (
    tester,
  ) async {
    final source = FakeCatalogSource();
    await openDialog(tester, source: source, isAlreadySaved: (address) => true);

    await tester.enterText(find.byType(TextField), 'https://source.test/front');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(
      find.text('https://source.test/front is already in your list'),
      findsOneWidget,
    );
    expect(source.requested, isEmpty);
  });

  testWidgets('an empty field asks for nothing', (tester) async {
    final source = FakeCatalogSource();
    await openDialog(tester, source: source);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(source.requested, isEmpty);
  });

  testWidgets('cancelling comes back with nothing', (tester) async {
    final dialog = await openDialog(tester, source: FakeCatalogSource());

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await dialog.result, isNull);
  });
}
