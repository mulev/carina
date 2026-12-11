// The search field across one browsing session: where it is drawn, what it
// still holds after the window changes shape, and how long the text behind it
// lives. Split out of `catalog_view_test.dart`, which is the session's own
// suite and already sits near 300 lines without these.
import 'package:carina/catalog.dart';
import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  /// A source that publishes its own search service, which is the one gate on
  /// every search affordance.
  FakeCatalogSource searchableSource() {
    final source = FakeCatalogSource()
      ..capabilities = const CatalogCapabilities(
        sourceDialect: 'test',
        searchTemplate: 'https://source.test/search?q={searchTerms}',
      );
    source.feeds[front] = catalogFeed(
      title: 'A source',
      entries: [
        catalogEntry(
          id: '1',
          title: 'Item 1',
          links: [catalogLink(href: 'https://source.test/1.epub')],
        ),
      ],
    );
    return source;
  }

  /// The wide window, where the rail draws the field at every level — which is
  /// what makes the field outlive the search that filled it.
  const wideWindow = Size(1376, 1032);

  Widget sessionOn(CatalogBrowseSpec spec) =>
      CatalogView(spec: spec, chrome: (context, chrome, body) => body);

  testWidgets('a rail the keyboard leaves nothing of still sends the query '
      'the reader typed', (tester) async {
    const searched = 'https://source.test/search?q=austen';
    final source = searchableSource();
    source.feeds[searched] = catalogFeed(
      title: 'Books: austen',
      entries: [
        catalogEntry(
          id: '3',
          title: 'Item 3',
          links: [catalogLink(href: 'https://source.test/3.epub')],
        ),
      ],
    );
    final spec = browseSpec(source: source, controllers: controllersFor());

    await pumpChrome(tester, sessionOn(spec), size: wideWindow);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CarinaSearchField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'austen');

    // The keyboard takes the window. An integration suite pins the window's
    // `devicePixelRatio` while the view reports its insets in physical pixels,
    // so the `Scaffold` is left with nothing to give the rail (`fablum-4v3d`)
    // — and the reader on a 1280x360 freeform window meets the same rail. The
    // window itself does not change, which is what the surface reads for its
    // band: it is still the wide one, with a rail of no height.
    tester.view.viewInsets = const FakeViewPadding(bottom: 1032);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    // The field is still there, still holding what was typed into it and
    // still holding focus: the element moved rather than being remade, so the
    // connection the reader's next keystroke — or their search key — arrives
    // on is the one that is still open.
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.controller.text, 'austen');
    expect(editable.focusNode.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(source.requested, contains(searched));
  });

  testWidgets("clearing a fruitless search empties the rail's field", (
    tester,
  ) async {
    const searched = 'https://source.test/search?q=zzzqqqnotathing';
    final source = searchableSource();
    // An empty answer is what draws the nothing-found region and its one
    // action (`catalog_body.dart:277-288`).
    source.feeds[searched] = catalogFeed(title: 'Books', entries: []);
    final spec = browseSpec(source: source, controllers: controllersFor());

    await pumpChrome(tester, sessionOn(spec), size: wideWindow);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CarinaSearchField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'zzzqqqnotathing');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(source.requested, contains(searched));

    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();

    // The field is the persistent one: wide windows build it whether or not
    // the front page is showing, so it is still mounted here and the text it
    // paints is the whole question.
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(CarinaSearchField),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, isEmpty);
  });

  testWidgets('a dismissal with the field still mounted releases the query '
      'text once, after the field is gone', (tester) async {
    final controllers = controllersFor();
    final spec = browseSpec(
      source: searchableSource(),
      controllers: controllers,
    );

    await pumpChrome(
      tester,
      Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(body: sessionOn(spec)),
            ),
          ),
          child: const Text('Browse'),
        ),
      ),
      size: wideWindow,
    );
    await tester.tap(find.text('Browse'));
    await tester.pumpAndSettle();

    // Focus and a draft are what make the window reachable: the pop moves
    // focus off the field, the field rebuilds on that change, and a rebuild
    // is what reads the controller again.
    await tester.tap(find.byType(CarinaSearchField));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'austen');
    await tester.pumpAndSettle();

    // The reverse transition IS the window. The route's widgets come down
    // only when it finishes, so a text controller released on the pop rather
    // than with the session is read by a field that is still on screen.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    expect(find.byType(CarinaSearchField), findsOneWidget);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // One owner, and it is the session's: the text went with the controller
    // that owns it, after the field reading it was gone.
    expect(
      () => controllers.search.textController.addListener(() {}),
      throwsA(isA<FlutterError>()),
    );
  });
}
