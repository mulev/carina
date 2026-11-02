import 'dart:convert';

import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/l10n/review_summary.dart';
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_app.dart';

/// Writes [review] where `--summary` looks for [locale]'s verdict.
void _writeReview(TargetApp app, String locale, Map<String, Object?> review) =>
    writeAppFile(app.l10nReviewFor(locale), jsonEncode(review));

/// The row [locale] got, out of [summary]'s `locales` list.
Map<String, Object?> _row(Map<String, Object?> summary, String locale) =>
    (summary['locales']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .firstWhere((row) => row['locale'] == locale);

void main() {
  group('summarizeReviews', () {
    test('rolls three locales up into one object', () {
      final app = writeL10nApp();
      _writeReview(app, 'de', {
        'overall': {
          'ship_ready': true,
          'accuracy': 4,
          'nativeness': 5,
          'ui_fit': 3,
          'weakest_dimension': 'ui_fit',
          'summary': 'ships',
        },
        'issues': {'commonLoading': <String, Object?>{}},
      });
      writeAppFile(app.l10nReviewFor('it'), '{');

      final summary = summarizeReviews(app, ArbLayout.of(app), [
        'de',
        'fr',
        'it',
      ]);

      expect(summary['reviewed'], 1);
      expect(summary['ship_ready'], 1);
      expect(_row(summary, 'de').keys.toList(), [
        'locale',
        'ship_ready',
        'accuracy',
        'nativeness',
        'ui_fit',
        'weakest',
        'issueCount',
        'summary',
      ]);
      expect(_row(summary, 'de')['weakest'], 'ui_fit');
      expect(_row(summary, 'fr'), {'locale': 'fr', 'status': 'missing'});
      expect(_row(summary, 'it')['status'], 'parse_error');
      expect(_row(summary, 'it')['error'], isNotEmpty);
    });

    test('counts a review only when ship_ready is not null', () {
      final app = writeL10nApp();
      _writeReview(app, 'de', {
        'overall': {'ship_ready': true},
      });
      _writeReview(app, 'fr', {
        'overall': {'ship_ready': false},
      });
      _writeReview(app, 'it', {
        'overall': {'ship_ready': null},
      });
      _writeReview(app, 'pt', {'issues': <String, Object?>{}});

      final summary = summarizeReviews(app, ArbLayout.of(app), [
        'de',
        'fr',
        'it',
        'pt',
      ]);

      expect(summary['reviewed'], 2);
      expect(summary['ship_ready'], 1);
    });

    test('counts ship_ready by identity', () {
      final app = writeL10nApp();
      _writeReview(app, 'de', {
        'overall': {'ship_ready': 1},
      });
      _writeReview(app, 'fr', {
        'overall': {'ship_ready': 'true'},
      });
      _writeReview(app, 'it', {
        'overall': {'ship_ready': true},
      });

      final summary = summarizeReviews(app, ArbLayout.of(app), [
        'de',
        'fr',
        'it',
      ]);

      expect(summary['ship_ready'], 1);
      expect(summary['reviewed'], 3);
    });

    test('counts the issues map', () {
      final app = writeL10nApp();
      _writeReview(app, 'de', {
        'issues': {
          'commonLoading': <String, Object?>{},
          'greeting': <String, Object?>{},
        },
      });
      _writeReview(app, 'fr', {'issues': null});

      final summary = summarizeReviews(app, ArbLayout.of(app), null);

      expect(_row(summary, 'de')['issueCount'], 2);
      expect(_row(summary, 'fr')['issueCount'], 0);
    });
  });

  group('carina l10n review --summary', () {
    test('prints the rollup as JSON', () async {
      final app = writeL10nApp();
      _writeReview(app, 'de', {
        'overall': {'ship_ready': true},
        'issues': {'greeting': <String, Object?>{}},
      });

      final run = await runCarina([
        'l10n',
        'review',
        '--summary',
        '--root',
        app.root,
      ]);

      expect(run.code, 0);
      final summary = jsonDecode(run.out) as Map<String, Object?>;
      expect(summary['reviewed'], 1);
      expect(summary['ship_ready'], 1);
      expect((summary['locales']! as List<Object?>).length, 2);
      expect(_row(summary, 'fr'), {'locale': 'fr', 'status': 'missing'});
    });
  });
}
