import 'package:carina/catalog.dart';
import 'package:carina/opds.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Gutenberg-style search result: a navigation entry pointing at a book
/// detail feed, carrying an optional [language].
CatalogEntry _entry(
  String id,
  String title, {
  String? author,
  String? language,
}) => CatalogEntry(
  id: id,
  title: title,
  author: author,
  language: language,
  links: [
    CatalogLink(
      href: 'https://www.gutenberg.org/ebooks/$id.opds',
      rel: CatalogLinkRel.subsection,
    ),
  ],
);

void main() {
  const merger = OpdsSearchResultMerger();

  test('folds two same-work entries in the same language into one card', () {
    final first = _entry(
      '1',
      'Majoor Frans',
      author: 'Bosboom',
      language: 'nl',
    );
    final second = _entry(
      '2',
      'Majoor Frans',
      author: 'Bosboom',
      language: 'nl',
    );

    final result = merger.merge([first, second]);

    expect(result, hasLength(1));
    expect(result.first.id, '1'); // first member is the representative
    expect(result.first.mergedMembers, hasLength(1));
    expect(result.first.mergedMembers.single.id, '2');
  });

  test('keeps different languages as separate cards', () {
    final dutch = _entry(
      '1',
      'Majoor Frans',
      author: 'Bosboom',
      language: 'nl',
    );
    final english = _entry(
      '2',
      'Majoor Frans',
      author: 'Bosboom',
      language: 'en',
    );

    final result = merger.merge([dutch, english]);

    expect(result, hasLength(2));
    expect(result.every((e) => e.mergedMembers.isEmpty), isTrue);
  });

  test('does not merge titles below the high-confidence threshold', () {
    final a = _entry('1', 'Majoor Frans', author: 'Bosboom', language: 'nl');
    final b = _entry(
      '2',
      'Wonderful Wizard of Oz',
      author: 'Baum',
      language: 'nl',
    );

    final result = merger.merge([a, b]);

    expect(result, hasLength(2));
  });

  test('passes a singleton through unchanged with no members', () {
    final only = _entry('1', 'Frankenstein', author: 'Shelley', language: 'en');

    final result = merger.merge([only]);

    expect(result, hasLength(1));
    expect(result.first.id, '1');
    expect(result.first.mergedMembers, isEmpty);
  });

  test(
    'folds three same-work entries into one representative + two members',
    () {
      final entries = [
        _entry('1', 'Frankenstein', author: 'Shelley', language: 'en'),
        _entry('2', 'Frankenstein', author: 'Shelley', language: 'en'),
        _entry('3', 'Frankenstein', author: 'Shelley', language: 'en'),
      ];

      final result = merger.merge(entries);

      expect(result, hasLength(1));
      expect(result.first.id, '1');
      expect(result.first.mergedMembers.map((e) => e.id), ['2', '3']);
    },
  );

  test('preserves first-seen order of representatives', () {
    final entries = [
      _entry('1', 'Frankenstein', author: 'Shelley', language: 'en'),
      _entry('2', 'Dracula', author: 'Stoker', language: 'en'),
      _entry('3', 'Frankenstein', author: 'Shelley', language: 'en'),
    ];

    final result = merger.merge(entries);

    expect(result.map((e) => e.id), ['1', '2']);
    expect(result.first.mergedMembers.single.id, '3');
  });

  test('treats two null languages as equal and merges them', () {
    final a = _entry('1', 'Frankenstein', author: 'Shelley');
    final b = _entry('2', 'Frankenstein', author: 'Shelley');

    final result = merger.merge([a, b]);

    expect(result, hasLength(1));
    expect(result.first.mergedMembers, hasLength(1));
  });

  test('keeps a null-language entry separate from a coded one', () {
    final unknown = _entry('1', 'Frankenstein', author: 'Shelley');
    final english = _entry(
      '2',
      'Frankenstein',
      author: 'Shelley',
      language: 'en',
    );

    final result = merger.merge([unknown, english]);

    expect(result, hasLength(2));
  });

  test('folds an audiobook member into the text representative', () {
    final text = _entry('1', 'Frankenstein', author: 'Shelley', language: 'en');
    final audio = CatalogEntry(
      id: '2',
      title: 'Frankenstein',
      author: 'Shelley',
      language: 'en',
      links: [
        CatalogLink(
          href: 'https://www.gutenberg.org/ebooks/2.opds',
          rel: CatalogLinkRel.subsection,
        ),
        CatalogLink(
          href: 'https://example.com/frankenstein.audiobook',
          type: 'application/audiobook+zip',
          rel: CatalogLinkRel.acquisition,
        ),
      ],
    );

    final result = merger.merge([text, audio]);

    expect(result, hasLength(1));
    expect(result.first.id, '1');
    expect(result.first.mergedMembers.single.id, '2');
  });
}
