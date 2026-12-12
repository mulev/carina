// Ported from fablum's test/features/opds/state/owned_books_test.dart. The
// donor's `SimilarBookSearch` and `LibraryMutationNotifier` become the two
// seams an app supplies: one lookup, and anything that fires when the app's
// collection changed.
import 'package:carina/catalog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';
import 'catalog_feed_builders.dart';

void main() {
  CatalogEntry item(String id) => catalogEntry(
    id: id,
    title: id,
    links: [catalogLink(href: '/$id')],
  );

  CatalogEntry folder(String id) => catalogEntry(
    id: id,
    links: [catalogNavigationLink(href: '/$id')],
  );

  OwnedItemMatch match(String id) => OwnedItemMatch(
    item: FakeOwnedItem(id: id, title: id, kind: epubKind),
    score: 0.93,
  );

  test('a match is a class, named per field, with no value equality', () {
    expect(match('a'), isA<OwnedItemMatch>());
    // Decided, not forgotten: nothing in carina or either app compares two
    // matches, so this type carries no `==`. See the slice's equality grep.
    expect(match('a'), isNot(match('a')));
  });

  test('a matched row answers with the copy and its score', () async {
    final lookup = FakeOwnedItemLookup()..matches['a'] = match('a');
    final owned = OwnedItems(lookup.call);
    await owned.refreshFor([item('a'), item('b')]);

    expect(owned.matchOf(item('a'))?.item.id, 'a');
    expect(owned.matchOf(item('a'))?.score, 0.93);
    expect(owned.contains(item('a')), isTrue);
    expect(owned.matchOf(item('b')), isNull);
    expect(owned.contains(item('b')), isFalse);
  });

  test('one refresh is one lookup, over every row at once', () async {
    final lookup = FakeOwnedItemLookup();
    final owned = OwnedItems(lookup.call);
    var notified = 0;
    owned.addListener(() => notified++);

    await owned.refreshFor([item('a'), item('b'), item('c')]);
    expect(lookup.calls, hasLength(1));
    expect(lookup.calls.single, hasLength(3));
    expect(notified, 1);
  });

  test('a list of folders is never read for', () async {
    final lookup = FakeOwnedItemLookup();
    final owned = OwnedItems(lookup.call);
    await owned.refreshFor([folder('authors'), folder('popular')]);
    expect(lookup.calls, isEmpty);
  });

  test(
    'an app that files items behind folders supplies its own rule',
    () async {
      final lookup = FakeOwnedItemLookup();
      final owned = OwnedItems(lookup.call, holdsItem: (_) => true);
      await owned.refreshFor([folder('a')]);
      expect(lookup.calls.single, hasLength(1));
    },
  );

  test(
    'a collection change re-runs the one lookup for the same rows',
    () async {
      final lookup = FakeOwnedItemLookup();
      final changes = ChangeNotifier();
      final owned = OwnedItems(lookup.call, collectionChanges: changes);
      await owned.refreshFor([item('a')]);
      expect(lookup.calls, hasLength(1));

      changes.notifyListeners();
      await Future<void>.delayed(Duration.zero);
      expect(lookup.calls, hasLength(2));
    },
  );

  test('a collection change after dispose runs no lookup', () async {
    final lookup = FakeOwnedItemLookup();
    final changes = ChangeNotifier();
    final owned = OwnedItems(lookup.call, collectionChanges: changes);
    await owned.refreshFor([item('a')]);
    owned.dispose();

    changes.notifyListeners();
    await Future<void>.delayed(Duration.zero);
    expect(lookup.calls, hasLength(1));
  });

  test('a lookup that fails marks nothing and never blocks the list', () async {
    final lookup = FakeOwnedItemLookup()..failure = StateError('no collection');
    final owned = OwnedItems(lookup.call);
    await owned.refreshFor([item('a')]);
    expect(owned.contains(item('a')), isFalse);
  });

  test(
    'clear drops every answer, and notifies only when it had some',
    () async {
      final lookup = FakeOwnedItemLookup()..matches['a'] = match('a');
      final owned = OwnedItems(lookup.call);
      await owned.refreshFor([item('a')]);

      var notified = 0;
      owned
        ..addListener(() => notified++)
        ..clear();
      expect(owned.contains(item('a')), isFalse);
      expect(notified, 1);

      owned.clear();
      expect(notified, 1);
    },
  );

  test('an appended page is one more lookup over the merged list', () async {
    final lookup = FakeOwnedItemLookup();
    final owned = OwnedItems(lookup.call);
    await owned.refreshFor([item('a')]);
    await owned.refreshFor([item('a'), item('b')]);

    expect(lookup.calls.map((call) => call.length), [1, 2]);
  });
}
