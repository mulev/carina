// Ported from fablum's mixins/opds_download_handler_*.dart suites — the
// download, duplicate, paywall and limit-gate cases. The donor's mixin needed
// a mounted State; carina's controller is a plain object, so the gate is
// asserted without pumping anything.
import 'package:carina/catalog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_chrome_harness.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry row(String id, {List<CatalogLink> links = const []}) =>
      catalogEntry(id: id, title: 'Item $id', links: links);

  CatalogEntry detailRow(String id) => catalogEntry(
    id: id,
    title: 'Item $id',
    links: [catalogNavigationLink(href: 'https://source.test/$id.detail')],
  );

  test('a row with files opens from the links it already carries', () async {
    final source = FakeCatalogSource();
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => CatalogCapabilities.stranger,
    );

    final view = await controller.open(
      row('1', links: [catalogLink(href: '/1.epub')]),
    );

    expect(view!.entry.id, '1');
    expect(view.feed.entries.single.id, '1');
    expect(source.requested, isEmpty);
  });

  test('a row with none asks the source for its detail response', () async {
    final source = FakeCatalogSource()
      ..feeds['https://source.test/1.detail'] = catalogFeed(
        title: 'Item 1',
        entries: [
          catalogEntry(
            id: 'detail',
            title: 'Item 1',
            links: [catalogLink(href: '/1.epub')],
          ),
        ],
      );
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => CatalogCapabilities.stranger,
    );

    final view = await controller.open(detailRow('1'));

    expect(source.requested, ['https://source.test/1.detail']);
    expect(view!.entry.acquisitionLinks.single.href, '/1.epub');
    // The id the row was tracked under survives the union.
    expect(view.entry.id, '1');
  });

  test('a detail request is made with the record the host answers', () async {
    const record = CatalogCapabilities(sourceDialect: 'gutenberg');
    final source = FakeCatalogSource()
      ..feeds['https://source.test/1.detail'] = catalogFeed();
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => record,
    );

    await controller.open(detailRow('1'));

    expect(source.caps['https://source.test/1.detail'], record);
  });

  test('a detail response that held nothing still opens the page', () async {
    final source = FakeCatalogSource()
      ..feeds['https://source.test/1.detail'] = catalogFeed();
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => CatalogCapabilities.stranger,
    );

    final view = await controller.open(detailRow('1'));

    expect(view!.error, isNull);
    expect(view.entry.id, '1');
  });

  test('a detail request that failed becomes the page\'s own ending', () async {
    final source = FakeCatalogSource()
      ..failures['https://source.test/1.detail'] = const CatalogGoneError(
        'https://source.test/1.detail',
      );
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => CatalogCapabilities.stranger,
    );

    final view = await controller.open(detailRow('1'));

    expect(view!.error, isA<CatalogGoneError>());
  });

  test('anything else that goes wrong is a network ending', () async {
    final source = FakeCatalogSource()
      ..failures['https://source.test/1.detail'] = StateError('socket');
    final controller = CatalogAcquisitionController(
      source: source,
      capabilities: () => CatalogCapabilities.stranger,
    );

    final view = await controller.open(detailRow('1'));

    expect(view!.error, isA<CatalogNetworkError>());
  });

  test('a row the collection holds opens the copy in hand', () async {
    final lookup = FakeOwnedItemLookup()..matches['1'] = ownedMatch('held');
    final owned = OwnedItems(lookup.call);
    addTearDown(owned.dispose);
    final entry = row('1', links: [catalogLink(href: '/1.epub')]);
    await owned.refreshFor([entry]);
    final opened = <String>[];
    final controller = CatalogAcquisitionController(
      source: FakeCatalogSource(),
      capabilities: () => CatalogCapabilities.stranger,
      ownedItems: owned,
      onOpenOwned: (item) async => opened.add(item.id),
    );

    final view = await controller.open(entry);

    expect(view, isNull);
    expect(opened, ['held']);
  });

  testWidgets('a refused gate acquires nothing', (tester) async {
    final acquired = <String>[];
    final controller = CatalogAcquisitionController(
      source: FakeCatalogSource(),
      capabilities: () => CatalogCapabilities.stranger,
      canAcquire: (_) async => false,
      onAcquire: (entry, link) async => acquired.add(link.href),
    );
    late BuildContext context;
    await pumpChrome(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox();
        },
      ),
    );

    await controller.acquire(row('1'), catalogLink(href: '/1.epub'), context);

    expect(acquired, isEmpty);
  });

  testWidgets('a cleared gate runs the app\'s own pipeline', (tester) async {
    final acquired = <String>[];
    final controller = CatalogAcquisitionController(
      source: FakeCatalogSource(),
      capabilities: () => CatalogCapabilities.stranger,
      canAcquire: (_) async => true,
      onAcquire: (entry, link) async => acquired.add(link.href),
    );
    late BuildContext context;
    await pumpChrome(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox();
        },
      ),
    );

    await controller.acquire(row('1'), catalogLink(href: '/1.epub'), context);

    expect(acquired, ['/1.epub']);
  });

  testWidgets('an app with no gate at all acquires', (tester) async {
    final acquired = <String>[];
    final controller = CatalogAcquisitionController(
      source: FakeCatalogSource(),
      capabilities: () => CatalogCapabilities.stranger,
      onAcquire: (entry, link) async => acquired.add(link.href),
    );
    late BuildContext context;
    await pumpChrome(
      tester,
      Builder(
        builder: (inner) {
          context = inner;
          return const SizedBox();
        },
      ),
    );

    await controller.acquire(row('1'), catalogLink(href: '/1.epub'), context);

    expect(acquired, ['/1.epub']);
  });

  test('the response a page is given holds exactly the row it is about', () {
    final entry = row('1', links: [catalogLink(href: '/1.epub')]);

    final feed = CatalogAcquisitionController.feedOf(entry);

    expect(feed.entries, [entry]);
    expect(feed.links, isEmpty);
  });
}
