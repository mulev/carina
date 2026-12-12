// The clauses port from fablum's `SortFieldExtension.sqlOrderBy`
// (`sort_option.dart:20-34`), including `COLLATE NOCASE` on title. The one
// deliberate deviation is asserted below: the donor ignores the requested
// direction for `lastOpened`, which is a product rule and stays with the app.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final schema = ItemSchema(
    appColumns: [ItemColumn('totalProgression', ItemColumnType.real)],
  );

  test('renders a contract field in the direction asked for', () {
    expect(
      const ItemSort(ItemSortField.addedAt).sqlOrderBy(schema),
      'addedAt ASC',
    );
    expect(
      const ItemSort(
        ItemSortField.addedAt,
        descending: true,
      ).sqlOrderBy(schema),
      'addedAt DESC',
    );
  });

  test('sorts titles case-insensitively', () {
    expect(
      const ItemSort(ItemSortField.title).sqlOrderBy(schema),
      'title COLLATE NOCASE ASC',
    );
    expect(
      const ItemSort(ItemSortField.title, descending: true).sqlOrderBy(schema),
      'title COLLATE NOCASE DESC',
    );
  });

  test('honours the direction on openedAt', () {
    expect(
      const ItemSort(
        ItemSortField.openedAt,
        descending: true,
      ).sqlOrderBy(schema),
      'openedAt DESC',
    );
    expect(
      const ItemSort(ItemSortField.openedAt).sqlOrderBy(schema),
      'openedAt ASC',
    );
  });

  test('orders by an app column the schema declares', () {
    expect(
      const ItemSort.column(
        'totalProgression',
        descending: true,
      ).sqlOrderBy(schema),
      'totalProgression DESC',
    );
  });

  test('orders by a contract column named directly', () {
    expect(const ItemSort.column('kind').sqlOrderBy(schema), 'kind ASC');
  });

  test('throws on a column the schema never declared', () {
    expect(
      () => const ItemSort.column('author').sqlOrderBy(schema),
      throwsArgumentError,
    );
  });

  test('throws rather than letting SQL through the column name', () {
    expect(
      () => const ItemSort.column(
        'title DESC; DROP TABLE items; --',
      ).sqlOrderBy(schema),
      throwsArgumentError,
    );
    expect(
      () => const ItemSort.column('"title"').sqlOrderBy(schema),
      throwsArgumentError,
    );
  });
}
