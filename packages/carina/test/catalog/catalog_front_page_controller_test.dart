// Ported from fablum's
// test/features/opds/controllers/opds_front_page_controller_test.dart. The
// donor's service becomes the fake source, and its repository write-back
// becomes the injected `rememberPrimaryWayIn` callback — carina stores
// nothing itself.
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

  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: id,
    links: [catalogLink(href: '/$id')],
  );

  CatalogFrontPageController controllerOn(
    FakeCatalogSource source, {
    Future<void> Function(String, String)? remember,
  }) => CatalogFrontPageController(
    source,
    sourceUrl: front,
    savedTitle: 'A saved source',
    rememberPrimaryWayIn: remember,
  );

  group('a source whose record already answers', () {
    FakeCatalogSource recorded() => FakeCatalogSource()
      ..capabilities = const CatalogCapabilities(
        primaryWayIn: 'https://source.test/popular',
      )
      ..feeds[front] = catalogFeed(
        title: 'The real name',
        entries: [wayIn('popular'), wayIn('authors')],
      )
      ..feeds['https://source.test/popular'] = catalogFeed(
        title: 'Popular',
        entries: [item('a')],
      );

    test('one open costs the root and the way in the record names', () async {
      final source = recorded();
      final controller = controllerOn(source);
      await controller.load();

      expect(source.requested, [front, 'https://source.test/popular']);
      expect(controller.state, CatalogFrontPageState.open);
      expect(controller.sourceTitle, 'The real name');
      expect(controller.items?.title, 'Popular');
      expect(controller.waysIn.map((e) => e.id), ['popular', 'authors']);
      expect(controller.primaryWayInUrl, 'https://source.test/popular');
      expect(controller.primaryWayInTitle, 'popular');
      expect(controller.rootListsItems, isFalse);
    });

    test('the ways in are live before the items are', () async {
      final source = recorded()
        ..pending['https://source.test/popular'] = Completer();
      final controller = controllerOn(source);
      final states = <CatalogFrontPageState>[];
      controller.addListener(() => states.add(controller.state));

      final loading = controller.load();
      await Future<void>.delayed(Duration.zero);
      expect(states, contains(CatalogFrontPageState.halfOpen));
      expect(controller.waysIn, isNotEmpty);

      source.pending['https://source.test/popular']!.complete(
        catalogFeed(entries: [item('a')]),
      );
      await loading;
      expect(controller.state, CatalogFrontPageState.open);
    });

    test('a failed items request keeps everything else on screen', () async {
      final source = recorded()
        ..failures['https://source.test/popular'] = const CatalogBusyError(
          'https://source.test/popular',
        );
      final controller = controllerOn(source);
      await controller.load();

      expect(controller.state, CatalogFrontPageState.noItems);
      expect(controller.itemError, isA<CatalogBusyError>());
      expect(controller.rootError, isNull);
      expect(controller.waysIn, isNotEmpty);
      expect(controller.failedWayInTitle, 'popular');
    });

    test('a fresh open owns no earlier failure', () async {
      final source = recorded()
        ..failures['https://source.test/popular'] = const CatalogBusyError(
          'https://source.test/popular',
        );
      final controller = controllerOn(source);
      await controller.load();
      expect(controller.itemError, isNotNull);

      source
        ..failures.clear()
        ..failures[front] = const CatalogGoneError(front);
      await controller.load();

      expect(controller.state, CatalogFrontPageState.noRoot);
      expect(controller.itemError, isNull);
      expect(controller.failedWayInTitle, isNull);
    });

    test('the retry asks the record itself rather than the root', () async {
      final source = recorded()
        ..failures['https://source.test/popular'] = const CatalogBusyError(
          'https://source.test/popular',
        );
      final controller = controllerOn(source);
      await controller.load();
      source.failures.clear();
      await controller.retryItems();

      expect(source.requested, [
        front,
        'https://source.test/popular',
        'https://source.test/popular',
      ]);
      expect(controller.state, CatalogFrontPageState.open);
    });
  });

  group('a source whose record answers nothing', () {
    FakeCatalogSource stranger() => FakeCatalogSource()
      ..feeds[front] = catalogFeed(
        title: 'A source',
        entries: [wayIn('authors'), wayIn('popular')],
      )
      ..feeds['https://source.test/authors'] = catalogFeed(
        entries: [wayIn('a-authors')],
      )
      ..feeds['https://source.test/popular'] = catalogFeed(
        entries: [item('a')],
      );

    test('the walk stops at the first way in that holds items', () async {
      final source = stranger();
      final remembered = <String>[];
      final controller = controllerOn(
        source,
        remember: (_, href) async => remembered.add(href),
      );
      await controller.load();

      expect(source.requested, [
        front,
        'https://source.test/authors',
        'https://source.test/popular',
      ]);
      expect(controller.primaryWayInUrl, 'https://source.test/popular');
      expect(remembered, ['https://source.test/popular']);
      expect(controller.state, CatalogFrontPageState.open);
    });

    test('the walk reads responses, never titles', () async {
      final source = FakeCatalogSource()
        ..feeds[front] = catalogFeed(
          entries: [wayIn('zzz-last-alphabetically')],
        )
        ..feeds['https://source.test/zzz-last-alphabetically'] = catalogFeed(
          entries: [item('a')],
        );
      final controller = controllerOn(source);
      await controller.load();

      expect(
        controller.primaryWayInUrl,
        'https://source.test/zzz-last-alphabetically',
      );
    });

    test('a root that lists items itself costs one request', () async {
      final source = FakeCatalogSource()
        ..feeds[front] = catalogFeed(entries: [item('a'), wayIn('authors')]);
      final controller = controllerOn(source);
      await controller.load();

      expect(source.requested, [front]);
      expect(controller.rootListsItems, isTrue);
      expect(controller.primaryWayInUrl, isNull);
      expect(controller.primaryWayInTitle, isNull);
      expect(controller.state, CatalogFrontPageState.open);
    });

    test('the record is read once per open, before the root', () async {
      final source = stranger();
      final controller = controllerOn(source);
      await controller.load();
      expect(source.probes, 1);
      expect(controller.capabilities, CatalogCapabilities.stranger);
    });
  });

  group('the record the root request spends', () {
    FakeCatalogSource recorded() => FakeCatalogSource()
      ..capabilities = const CatalogCapabilities(
        requestTimeout: Duration(seconds: 20),
      )
      ..feeds[front] = catalogFeed(entries: [item('a')]);

    test('is the source\'s own, not the stranger\'s', () async {
      final source = recorded();
      await controllerOn(source).load();

      expect(
        source.caps[front]!.requestTimeout,
        const Duration(seconds: 20),
        reason: 'the root is what the recorded timeout was recorded for',
      );
    });

    test('is the stranger when the record cannot be read', () async {
      final source = recorded()..probeFailure = StateError('no database');
      final controller = controllerOn(source);

      await controller.load();

      // Main's `capabilitiesFor` swallows every failure into the stranger
      // (`opds_service.dart:99-111` at fablum's 3eb75a2e), so no caller can
      // fail on it and the source still opens.
      expect(controller.state, CatalogFrontPageState.open);
      expect(controller.capabilities, CatalogCapabilities.stranger);
      expect(source.caps[front], CatalogCapabilities.stranger);
    });
  });

  test(
    'an app that files items behind folders supplies its own rule',
    () async {
      final source = FakeCatalogSource()
        ..feeds[front] = catalogFeed(
          entries: [
            catalogEntry(
              id: 'item-1',
              links: [catalogNavigationLink(href: 'https://source.test/i/1')],
            ),
          ],
        );
      final controller = CatalogFrontPageController(
        source,
        sourceUrl: front,
        savedTitle: 'A saved source',
        holdsItem: (entry) => entry.id.startsWith('item-'),
      );
      await controller.load();

      expect(controller.waysIn, isEmpty);
      expect(controller.rootListsItems, isTrue);
      expect(source.requested, [front]);
    },
  );
}
