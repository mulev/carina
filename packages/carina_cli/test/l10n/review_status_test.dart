import 'dart:io';

import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/l10n/review_status.dart';
import 'package:test/test.dart';

import 'l10n_app.dart';

void main() {
  group('ReviewStatus.scan', () {
    test('every locale with an ARB and no review is pending', () {
      final app = writeL10nApp();
      final status = ReviewStatus.scan(app, ArbLayout.of(app));
      expect(status.pending, ['de', 'fr']);
      expect(status.done, isEmpty);
      expect(status.missingArb, isEmpty);
    });

    test('a locale with a review file is done', () {
      final app = writeL10nApp();
      writeAppFile(app.l10nReviewFor('de'), '{}');
      final status = ReviewStatus.scan(app, ArbLayout.of(app));
      expect(status.pending, ['fr']);
      expect(status.done, ['de']);
    });

    test('--force treats a reviewed locale as pending', () {
      final app = writeL10nApp();
      writeAppFile(app.l10nReviewFor('de'), '{}');
      final status = ReviewStatus.scan(app, ArbLayout.of(app), force: true);
      expect(status.pending, ['de', 'fr']);
      expect(status.done, isEmpty);
    });

    test('--only keeps the order it was given', () {
      final app = writeL10nApp();
      final status = ReviewStatus.scan(
        app,
        ArbLayout.of(app),
        only: ['fr', 'de'],
      );
      expect(status.pending, ['fr', 'de']);
    });

    test('a locale with no ARB lands in neither bucket', () {
      final app = writeL10nApp();
      final status = ReviewStatus.scan(
        app,
        ArbLayout.of(app),
        only: ['de', 'xx'],
      );
      expect(status.pending, ['de']);
      expect(status.done, isEmpty);
      expect(status.missingArb, ['xx']);
    });

    test('the empty element of --only "de," is kept', () {
      final app = writeL10nApp();
      final status = ReviewStatus.scan(
        app,
        ArbLayout.of(app),
        only: ['de', ''],
      );
      expect(status.pending, ['de']);
      expect(status.missingArb, ['']);
    });

    test('render emits the four keys with two-space indent', () {
      final app = writeL10nApp();
      final status = ReviewStatus.scan(app, ArbLayout.of(app));
      expect(
        status.render(),
        '''
{
  "pending": [
    "de",
    "fr"
  ],
  "done": [],
  "pendingCount": 2,
  "doneCount": 0
}'''
            .trim(),
      );
    });

    test('scanning creates nothing', () {
      final app = writeL10nApp();
      ReviewStatus.scan(app, ArbLayout.of(app));
      expect(Directory(app.l10nReviewsDir).existsSync(), isFalse);
    });
  });
}
