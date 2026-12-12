// Ported from fablum's
// test/features/opds/controllers/opds_front_page_states_test.dart: one case
// per state a source can leave the front page in.
import 'dart:async';

import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  CatalogEntry wayIn(String name) => catalogEntry(
    id: name,
    title: name,
    links: [catalogNavigationLink(href: 'https://source.test/$name')],
  );

  CatalogFrontPageController controllerOn(FakeCatalogSource source) =>
      CatalogFrontPageController(
        source,
        sourceUrl: front,
        savedTitle: 'A saved source',
      );

  test('a root that will not read is noRoot, and names nothing else', () async {
    final source = FakeCatalogSource()
      ..failures[front] = const CatalogGoneError(front);
    final controller = controllerOn(source);
    await controller.load();

    expect(controller.state, CatalogFrontPageState.noRoot);
    expect(controller.rootError, isA<CatalogGoneError>());
    expect(controller.waysIn, isEmpty);
    expect(controller.sourceTitle, 'A saved source');
  });

  test('neither ways in nor items: nothing to show', () async {
    final source = FakeCatalogSource()
      ..feeds[front] = catalogFeed(title: 'An empty source');
    final controller = controllerOn(source);
    await controller.load();

    expect(controller.state, CatalogFrontPageState.nothingToShow);
    expect(controller.rootError, isNull);
    expect(controller.sourceTitle, 'An empty source');
  });

  test('a way in that leaves the source is not a way in', () async {
    final source = FakeCatalogSource()
      ..feeds[front] = catalogFeed(
        entries: [
          catalogEntry(
            id: 'social',
            title: 'Follow us',
            links: [catalogNavigationLink(href: 'https://elsewhere.test/x')],
          ),
        ],
      );
    final controller = controllerOn(source);
    await controller.load();

    expect(controller.waysIn, isEmpty);
    expect(controller.state, CatalogFrontPageState.nothingToShow);
  });

  test(
    'ways in whose items will not read is noItems, not nothingToShow',
    () async {
      final source = FakeCatalogSource()
        ..feeds[front] = catalogFeed(entries: [wayIn('popular')])
        ..failures['https://source.test/popular'] = const CatalogNetworkError(
          'https://source.test/popular',
        );
      final controller = controllerOn(source);
      await controller.load();

      expect(controller.state, CatalogFrontPageState.noItems);
      expect(controller.waysIn, hasLength(1));
    },
  );

  test('a walk that finds no items anywhere still opens', () async {
    final source = FakeCatalogSource()
      ..feeds[front] = catalogFeed(entries: [wayIn('authors')])
      ..feeds['https://source.test/authors'] = catalogFeed();
    final controller = controllerOn(source);
    await controller.load();

    expect(controller.state, CatalogFrontPageState.open);
    expect(controller.items, isNull);
    expect(controller.waysIn, hasLength(1));
  });

  test('opening starts at opening and notifies before anything arrives', () {
    final source = FakeCatalogSource()..pending[front] = Completer();
    final controller = controllerOn(source);
    final states = <CatalogFrontPageState>[];
    controller
      ..addListener(() => states.add(controller.state))
      ..load();

    expect(states, [CatalogFrontPageState.opening]);
    source.pending[front]!.complete(catalogFeed());
  });

  test('the six states are the whole set', () {
    expect(CatalogFrontPageState.values, hasLength(6));
  });
}
