// New in carina: the half of fablum's 515-line OpdsCatalogLevels that had no
// file of its own, and therefore no test of its own.
//
// Everything here runs with a CatalogSession and no source at all, which is
// the whole point of the split: trail behaviour was previously only reachable
// through a controller that fetched.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  const front = 'https://source.test/front';

  CatalogCrumbStack stackOn(CatalogSession session) => CatalogCrumbStack(
    session: session,
    rootUrl: front,
    rootTitle: 'A saved source',
  );

  CatalogCrumb crumb(String url, {String? summary}) =>
      CatalogCrumb(url: url, title: url, summary: summary);

  test('a fresh stack is one crumb deep, at the front page', () {
    final stack = stackOn(CatalogSession());
    expect(stack.depth, 1);
    expect(stack.rootUrl, front);
    expect(stack.title, 'A saved source');
    expect(stack.crumbs.single.url, front);
    expect(stack.offset, 0);
    expect(stack.restoredPlace, isFalse);
    expect(stack.openItem, isNull);
  });

  test('a crumb carries the note the source wrote on the row', () {
    final stack = stackOn(CatalogSession())
      ..push(crumb('/shelf', summary: '18 items'));
    expect(stack.depth, 2);
    expect(stack.last.summary, '18 items');
    expect(stack.crumbs.map((c) => c.url), [front, '/shelf']);
  });

  test('popTo drops every crumb below it and answers the one on screen', () {
    final stack = stackOn(CatalogSession())
      ..push(crumb('/shelf'))
      ..push(crumb('/author'))
      ..push(crumb('/deeper'));
    expect(stack.popTo(1).url, '/shelf');
    expect(stack.depth, 2);
  });

  test('reset goes back to the front page', () {
    final stack = stackOn(CatalogSession())
      ..push(crumb('/shelf'))
      ..reset();
    expect(stack.depth, 1);
    expect(stack.crumbs.single.url, front);
  });

  test('replaceLast swaps the deepest crumb rather than stacking one', () {
    final stack = stackOn(CatalogSession())
      ..push(crumb('/search?q=a'))
      ..replaceLast(crumb('/search?q=b'));
    expect(stack.depth, 2);
    expect(stack.last.url, '/search?q=b');
  });

  group('the open item', () {
    final entry = catalogEntry(
      id: 'item-1',
      title: 'An item',
      summary: 'A note',
      links: [catalogNavigationLink(href: '/items/1')],
    );

    test('ends the trail while its page is up, and comes off again', () {
      final stack = stackOn(CatalogSession())..showItem(entry);
      expect(stack.crumbs.map((c) => c.url), [front, '/items/1']);
      expect(stack.crumbs.last.title, 'An item');
      expect(stack.crumbs.last.summary, 'A note');
      expect(stack.depth, 1, reason: 'an open item is not a level');
      expect(stack.openItem, entry);

      stack.showItem(null);
      expect(stack.crumbs.map((c) => c.url), [front]);
      expect(stack.openItem, isNull);
    });

    test('a row the source published no address for falls back to its id', () {
      final stack = stackOn(CatalogSession())
        ..showItem(catalogEntry(id: 'bare', title: 'Bare'));
      expect(stack.crumbs.last.url, 'bare');
    });

    test('a way out followed from its page makes it a level first', () {
      final stack = stackOn(CatalogSession())
        ..showItem(entry)
        ..push(crumb('/by/austen'));
      expect(stack.crumbs.map((c) => c.url), [front, '/items/1', '/by/austen']);
      expect(stack.depth, 3);
    });
  });

  group('renameRoot', () {
    test('replaces crumb zero once the source says what it is called', () {
      final stack = stackOn(CatalogSession())..renameRoot('The real name');
      expect(stack.crumbs.first.title, 'The real name');
      expect(stack.crumbs.first.url, front);
    });

    test('ignores a blank name and a name that changes nothing', () {
      final stack = stackOn(CatalogSession())
        ..push(crumb('/shelf'))
        ..renameRoot('   ')
        ..renameRoot('A saved source');
      expect(stack.crumbs.first.title, 'A saved source');
      expect(stack.depth, 2, reason: 'only crumb zero ever moves');
    });
  });

  group('the scroll offset', () {
    test('is recorded where the host says the list stands', () {
      final stack = stackOn(CatalogSession())..trackScroll(240);
      expect(stack.offset, 240);
    });

    test('a new level opens where every list opens', () {
      final stack = stackOn(CatalogSession())
        ..trackScroll(240)
        ..push(crumb('/shelf'));
      expect(stack.offset, 0);
    });

    test('keepPlaceAcrossBand hands the current offset back, once', () {
      final stack = stackOn(CatalogSession())
        ..trackScroll(240)
        ..keepPlaceAcrossBand();
      expect(stack.takePendingOffset(), 240);
      expect(stack.takePendingOffset(), isNull);
    });

    test('a list that never moved asks for nothing', () {
      final stack = stackOn(CatalogSession())..keepPlaceAcrossBand();
      expect(stack.takePendingOffset(), isNull);
    });
  });

  group('the session', () {
    test('remember writes the trail, the offset and the two answers', () {
      final session = CatalogSession();
      final entry = catalogEntry(id: 'open');
      stackOn(session)
        ..push(crumb('/shelf'))
        ..showItem(entry)
        ..trackScroll(120)
        ..remember(language: 'fr', kind: epubKind);

      final place = session.placeFor(front)!;
      expect(place.crumbs.map((c) => c.url), [front, '/shelf']);
      expect(place.offset, 120);
      expect(place.language, 'fr');
      expect(place.kind, epubKind);
      expect(place.openItem, entry);
    });

    test('restoreFrom puts the trail, offset and open item back', () {
      final entry = catalogEntry(
        id: 'open',
        title: 'An item',
        links: [catalogNavigationLink(href: '/items/1')],
      );
      final stack = stackOn(CatalogSession());
      final restored = stack.restoreFrom(
        CatalogPlace(
          crumbs: [
            const CatalogCrumb(url: front, title: 'A source'),
            const CatalogCrumb(url: '/shelf', title: 'A shelf'),
          ],
          offset: 360,
          language: 'fr',
          kind: epubKind,
          openItem: entry,
        ),
      );

      expect(restored, entry);
      expect(stack.restoredPlace, isTrue);
      expect(stack.depth, 2);
      expect(stack.last.url, '/shelf');
      expect(stack.openItem, entry);
      expect(stack.crumbs.last.url, '/items/1');
      expect(stack.offset, 360);
      expect(stack.takePendingOffset(), 360);
    });

    test('a place with no crumbs leaves the trail it opened with', () {
      final stack = stackOn(CatalogSession())
        ..restoreFrom(const CatalogPlace(crumbs: []));
      expect(stack.crumbs.single.url, front);
      expect(stack.restoredPlace, isTrue);
    });
  });

  test('a crumb is equal to another carrying the same three answers', () {
    expect(crumb('/a', summary: 'n'), crumb('/a', summary: 'n'));
    expect(
      crumb('/a', summary: 'n').hashCode,
      crumb('/a', summary: 'n').hashCode,
    );
    expect(crumb('/a'), isNot(crumb('/b')));
    expect(crumb('/a').toString(), contains('CatalogCrumb(/a'));
  });
}
