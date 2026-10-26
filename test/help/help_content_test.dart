// The help content model is new: fablum and komiro both hard-code their help
// copy into widgets, so there is no donor test. These cases pin the defaults a
// migrating app relies on when it omits an argument.
import 'package:carina/help.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HelpContent', () {
    test('defaults to no sections and no FAQ', () {
      const content = HelpContent();
      expect(content.sections, isEmpty);
      expect(content.faq, isEmpty);
    });

    test('keeps the sections and entries it was given, in order', () {
      const content = HelpContent(
        sections: [
          HelpSection(rows: [HelpFaqRow()]),
          HelpSection(title: 'Legal', rows: []),
        ],
        faq: [HelpFaqEntry(question: 'Q', answer: 'A')],
      );

      expect(content.sections, hasLength(2));
      expect(content.sections.first.rows.single, isA<HelpFaqRow>());
      expect(content.sections.last.title, 'Legal');
      expect(content.faq.single.question, 'Q');
    });
  });

  group('HelpSection', () {
    test('renders no header when the app passes no title', () {
      const section = HelpSection(rows: []);
      expect(section.title, isNull);
    });
  });

  group('HelpActionRow', () {
    test('shows a chevron unless the app turns it off', () {
      final navigates = HelpActionRow(
        icon: Icons.privacy_tip_outlined,
        label: 'Privacy',
        onTap: () {},
      );
      final acts = HelpActionRow(
        icon: Icons.refresh,
        label: 'Show tips again',
        onTap: () {},
        showChevron: false,
      );

      expect(navigates.showChevron, isTrue);
      expect(acts.showChevron, isFalse);
    });
  });

  group('HelpFaqRow', () {
    test('defaults its icon and leaves the label to carina', () {
      const row = HelpFaqRow();
      expect(row.icon, Icons.help_outline);
      expect(row.label, isNull);
    });

    test('takes the app word for it when the app has one', () {
      const row = HelpFaqRow(icon: Icons.quiz_outlined, label: 'Questions');
      expect(row.icon, Icons.quiz_outlined);
      expect(row.label, 'Questions');
    });
  });

  group('HelpCustomRow', () {
    test('carries the app widget unchanged', () {
      const child = SizedBox(key: Key('composer'));
      const row = HelpCustomRow(child: child);
      expect(row.child, same(child));
    });
  });

  group('HelpFaqEntry', () {
    test('accepts a null category and a null link', () {
      const entry = HelpFaqEntry(question: 'Q', answer: 'A');
      expect(entry.category, isNull);
      expect(entry.link, isNull);
    });

    test('carries a link the FAQ view renders under the answer', () {
      final link = HelpFaqLink(label: 'Open settings', onFollow: () {});
      final entry = HelpFaqEntry(
        question: 'Q',
        answer: 'A',
        category: 'General',
        link: link,
      );

      expect(entry.category, 'General');
      expect(entry.link, same(link));
    });
  });

  test('a row is one of exactly three kinds', () {
    const rows = <HelpRow>[HelpFaqRow(), HelpCustomRow(child: SizedBox())];
    // The switch is exhaustive because HelpRow is sealed: a fourth kind added
    // later stops compiling here and in the hub until both render it.
    final kinds = [
      for (final row in rows)
        switch (row) {
          HelpActionRow() => 'action',
          HelpFaqRow() => 'faq',
          HelpCustomRow() => 'custom',
        },
    ];
    expect(kinds, ['faq', 'custom']);
  });
}
