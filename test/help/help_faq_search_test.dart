// Ports the intent of fablum's
// `test/features/help/help_faq_test.dart:82-119` — the search cases — into
// pure Dart. The donor could only reach its filter through a widget pump
// because the entry list was built inside the view's State; carina's entry
// list arrives from the app, so the grouping is a function and the cases run
// without a tester.
import 'package:carina/help.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const library = 'Library';
  const reader = 'Reader';

  const entries = [
    HelpFaqEntry(
      question: 'How do I add an item?',
      answer: 'Tap the + button in the top-right corner.',
      category: library,
    ),
    HelpFaqEntry(
      question: 'Which formats are supported?',
      answer: 'Anything the app registered a reader for.',
      category: library,
    ),
    HelpFaqEntry(
      question: 'How do I turn a page?',
      answer: 'Swipe, or tap the edge of the screen.',
      category: reader,
    ),
    HelpFaqEntry(
      question: 'Does it work offline?',
      answer: 'Everything already downloaded works with no connection.',
    ),
  ];

  List<String> questionsIn(HelpFaqGroup group) =>
      group.entries.map((e) => e.question).toList();

  group('groupFaqEntries', () {
    test('groups by category in first-appearance order', () {
      final groups = groupFaqEntries(entries);

      expect(groups.map((g) => g.title).toList(), [library, reader, null]);
    });

    test('keeps entry order inside a group', () {
      final groups = groupFaqEntries(entries);

      expect(questionsIn(groups.first), [
        'How do I add an item?',
        'Which formats are supported?',
      ]);
    });

    test('an entry with no category forms its own untitled group', () {
      final groups = groupFaqEntries(entries);
      final untitled = groups.singleWhere((g) => g.title == null);

      expect(questionsIn(untitled), ['Does it work offline?']);
    });

    test('an empty entry list produces no groups', () {
      expect(groupFaqEntries(const []), isEmpty);
    });

    test('a query matches question text', () {
      final groups = groupFaqEntries(entries, query: 'turn a page');

      expect(groups.map((g) => g.title).toList(), [reader]);
      expect(questionsIn(groups.single), ['How do I turn a page?']);
    });

    test('a query matches answer text', () {
      final groups = groupFaqEntries(entries, query: 'top-right corner');

      expect(questionsIn(groups.single), ['How do I add an item?']);
    });

    test('a query that matches nothing returns no groups', () {
      expect(groupFaqEntries(entries, query: 'xyznonexistent'), isEmpty);
    });

    test('a group the query empties is dropped, the others stay', () {
      final groups = groupFaqEntries(entries, query: 'swipe');

      expect(groups.map((g) => g.title).toList(), [reader]);
    });

    test('matching ignores case', () {
      final groups = groupFaqEntries(entries, query: 'FORMATS');

      expect(questionsIn(groups.single), ['Which formats are supported?']);
    });

    test('matching keeps surrounding whitespace', () {
      // As typed, not trimmed: a trailing space is a narrowing the user made
      // on purpose, and dropping it silently widens their search.
      expect(groupFaqEntries(entries, query: '  offline  '), isEmpty);
      expect(questionsIn(groupFaqEntries(entries, query: 'offline').single), [
        'Does it work offline?',
      ]);
    });

    test('a query of spaces matches what contains one', () {
      final all = groupFaqEntries(entries).map((g) => g.title).toList();

      // Every sample question has a space in it, so a single space matches
      // them all — raw matching, not a blank-query special case.
      expect(
        groupFaqEntries(entries, query: ' ').map((g) => g.title).toList(),
        all,
      );
    });

    test('two entries sharing a category stay in one group', () {
      final groups = groupFaqEntries(const [
        HelpFaqEntry(question: 'a', answer: '1', category: library),
        HelpFaqEntry(question: 'b', answer: '2', category: reader),
        HelpFaqEntry(question: 'c', answer: '3', category: library),
      ]);

      expect(groups, hasLength(2));
      expect(questionsIn(groups.first), ['a', 'c']);
    });
  });
}
