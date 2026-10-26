// New in carina: no donor equivalent exists, because fablum's catalog talked
// to a concrete OPDS service.
//
// The contract is the whole of what carina asks a remote source for, so the
// one thing worth pinning is that an app can satisfy it without implementing
// anything else — and that a source nothing is known about answers the
// stranger rather than throwing.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'catalog_feed_builders.dart';

/// The smallest source an app could write: three members and no more.
class MinimalSource implements CatalogSource {
  @override
  Future<CatalogFeed> fetch(
    Uri address, {
    CatalogCapabilities caps = CatalogCapabilities.stranger,
  }) async => catalogFeed(title: address.path);

  @override
  Future<CatalogFeed> search(
    String terms, {
    required CatalogCapabilities caps,
  }) async => catalogFeed(title: terms);

  @override
  Future<CatalogCapabilities> probe(Uri root) async =>
      CatalogCapabilities.stranger;
}

void main() {
  test('three members are the whole contract', () async {
    final source = MinimalSource();
    expect(
      (await source.fetch(Uri.parse('https://source.test/front'))).title,
      '/front',
    );
    expect(
      (await source.search('austen', caps: CatalogCapabilities.stranger)).title,
      'austen',
    );
    expect(
      await source.probe(Uri.parse('https://source.test/front')),
      CatalogCapabilities.stranger,
    );
  });

  test('the fake every other suite runs on satisfies it too', () async {
    final source = FakeCatalogSource()
      ..feeds['https://source.test/front'] = catalogFeed(title: 'A source')
      ..capabilities = const CatalogCapabilities(
        searchTemplate: 'https://source.test/s?q={searchTerms}',
      );

    expect(
      (await source.fetch(Uri.parse('https://source.test/front'))).title,
      'A source',
    );
    expect(
      await source.probe(Uri.parse('https://source.test/front')),
      source.capabilities,
    );
    expect(source.probes, 1);
  });

  test(
    'an address nothing was scripted for ends as gone, never as a throw',
    () async {
      final source = FakeCatalogSource();
      await expectLater(
        source.fetch(Uri.parse('https://source.test/missing')),
        throwsA(isA<CatalogGoneError>()),
      );
    },
  );
}
