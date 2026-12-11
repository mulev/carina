// Ported from fablum's catalog_open_book_test.dart. It is 21b's rather than
// 21a's because the thing under test owns ScrollControllers and a post-frame
// callback, which 21a's headless rule forbade.
import 'package:carina/catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CatalogItemPageSpec page(String title) =>
      CatalogItemPageSpec(title: title, body: (_) => Text(title));

  test('nothing is open until something is shown', () {
    final open = CatalogOpenItem();

    expect(open.isOpen, isFalse);
    expect(open.page, isNull);
    expect(open.offset, 0);
  });

  test('showing an item keeps it until it is finished', () {
    final open = CatalogOpenItem();
    var closed = false;

    open.show(page('An item')).then((_) => closed = true);

    expect(open.isOpen, isTrue);
    expect(open.page?.title, 'An item');
    expect(closed, isFalse);
  });

  test('finishing lets the acquire that awaited it return', () async {
    final open = CatalogOpenItem();
    final closed = open.show(page('An item'));

    open.finish();

    await closed;
    expect(open.isOpen, isFalse);
  });

  test('a second item finishes the first', () async {
    final open = CatalogOpenItem();
    final first = open.show(page('First'));

    final second = open.show(page('Second'));

    await first;
    expect(open.page?.title, 'Second');
    open.finish();
    await second;
  });

  test('a second item opens at its own top', () {
    final open = CatalogOpenItem()..show(page('First'));
    final pane = open.paneScroll();

    open
      ..show(page('Second'))
      ..finish();

    expect(open.offset, 0);
    expect(identical(open.paneScroll(), pane), isFalse);
    open.finish();
  });

  test('disposing releases the controllers without finishing the item', () {
    final open = CatalogOpenItem()
      ..show(page('An item'))
      ..paneScroll()
      ..dispose();

    // The page is still recorded: a surface being torn down must not ask for
    // a rebuild, which is what `finish` would do.
    expect(open.page?.title, 'An item');
  });

  testWidgets('the sheet controller is put back where the pane was left', (
    tester,
  ) async {
    final open = CatalogOpenItem()..show(page('An item'));
    final sheet = ScrollController();
    addTearDown(sheet.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: open.sheetScroll(sheet),
          children: [
            for (var i = 0; i < 50; i++)
              SizedBox(height: 40, child: Text('$i')),
          ],
        ),
      ),
    );
    sheet.jumpTo(200);
    await tester.pump();

    expect(open.offset, 200);
    open.finish();
  });

  testWidgets('the same sheet controller is only hooked once', (tester) async {
    final open = CatalogOpenItem()..show(page('An item'));
    final sheet = ScrollController();
    addTearDown(sheet.dispose);

    expect(identical(open.sheetScroll(sheet), open.sheetScroll(sheet)), isTrue);
    open.finish();
  });

  test('dropping the sheet controller forgets it', () {
    final open = CatalogOpenItem()..show(page('An item'));
    final sheet = ScrollController();
    addTearDown(sheet.dispose);

    open
      ..sheetScroll(sheet)
      ..dropSheetScroll();

    expect(identical(open.sheetScroll(sheet), sheet), isTrue);
    open.finish();
  });

  test('which shape is up is the surface\'s to record', () {
    final open = CatalogOpenItem()..sheetIsUp = true;

    expect(open.sheetIsUp, isTrue);
  });
}
