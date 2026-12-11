import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:carina_cli/src/doctor/target_app.dart';
import 'package:carina_cli/src/l10n/arb_layout.dart';
import 'package:carina_cli/src/l10n/review_apply.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_app.dart';
import 'l10n_fixture.dart';

/// Writes [review] where `--apply` looks for [locale]'s verdict.
void _writeReview(TargetApp app, String locale, Map<String, Object?> review) =>
    writeAppFile(app.l10nReviewFor(locale), jsonEncode(review));

/// A fixture app whose template holds [en] and whose German ARB holds [de].
///
/// The defaults are the one translated key most cases drive a suggestion at.
TargetApp _appWith({
  Map<String, dynamic> en = const {'@@locale': 'en', 'commonRetry': 'Retry'},
  Map<String, dynamic> de = const {
    '@@locale': 'de',
    'commonRetry': 'Wiederholen',
  },
}) {
  final app = writeL10nApp();
  writeArb(p.join(app.root, 'lib', 'l10n', 'app_en.arb'), en);
  writeArb(p.join(app.root, 'lib', 'l10n', 'app_de.arb'), de);
  return app;
}

/// One suggestion for [key], as a review file's `issues` map.
Map<String, Object?> _suggest(String key, Object? suggested) => {
  'issues': {
    key: {'suggested': suggested},
  },
};

void main() {
  group('placeholderNames', () {
    test('keeps the regex quirk the Python shipped', () {
      expect(placeholderNames('{count, plural, =1{Book} other{Books}}'), {
        'count',
        'Book',
        'Books',
      });
      expect(placeholderNames(42), isEmpty);
    });
  });

  group('planReviewApply', () {
    test('merges a clean suggestion without writing it', () {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));
      final layout = ArbLayout.of(app);

      final plan = planReviewApply(app: app, layout: layout);

      expect(plan.applied, [
        {'locale': 'de', 'key': 'commonRetry'},
      ]);
      expect(plan.skipped, isEmpty);
      expect(plan.writes.keys, [layout.arbFor('de')]);
      expect(
        jsonDecode(plan.writes[layout.arbFor('de')]!),
        containsPair('commonRetry', 'Erneut versuchen'),
      );
      expect(
        File(layout.arbFor('de')).readAsStringSync(),
        contains('Wiederholen'),
      );
    });

    test('refuses a key the ARB does not have', () {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonGone', 'Fort'));

      final plan = planReviewApply(app: app, layout: ArbLayout.of(app));

      expect(plan.skipped, [
        {'locale': 'de', 'key': 'commonGone', 'reason': 'key_not_in_arb'},
      ]);
      expect(plan.applied, isEmpty);
      expect(plan.writes, isEmpty);
    });

    test('refuses a suggestion that drops a placeholder', () {
      final app = _appWith(
        en: {
          '@@locale': 'en',
          'downloading': 'Downloading {title}, {count} left',
        },
        de: {
          '@@locale': 'de',
          'downloading': 'Lade {title} herunter, {count} übrig',
        },
      );
      _writeReview(
        app,
        'de',
        _suggest('downloading', 'Lade herunter, {count} übrig'),
      );

      final plan = planReviewApply(app: app, layout: ArbLayout.of(app));

      expect(plan.skipped, [
        {
          'locale': 'de',
          'key': 'downloading',
          'reason': 'placeholder_mismatch',
          'expected': ['count', 'title'],
          'got': ['count'],
        },
      ]);
      expect(plan.applied, isEmpty);
      expect(plan.writes, isEmpty);
    });

    test('skips a blank suggestion without a row', () {
      final app = _appWith(
        en: {'@@locale': 'en', 'a': 'A', 'b': 'B', 'c': 'C'},
        de: {'@@locale': 'de', 'a': 'A', 'b': 'B', 'c': 'C'},
      );
      _writeReview(app, 'de', {
        'issues': {
          'a': {'suggested': null},
          'b': {'suggested': ''},
          'c': {'suggested': '   '},
        },
      });

      final plan = planReviewApply(app: app, layout: ArbLayout.of(app));

      expect(plan.applied, isEmpty);
      expect(plan.skipped, isEmpty);
      expect(plan.writes, isEmpty);
    });

    test('reports nothing when the suggestion is already the ARB value', () {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonRetry', 'Wiederholen'));

      final plan = planReviewApply(app: app, layout: ArbLayout.of(app));

      expect(plan.applied, isEmpty);
      expect(plan.skipped, isEmpty);
      expect(plan.writes, isEmpty);
    });

    test('skips a locale whose ARB is missing', () {
      final app = _appWith();
      final layout = ArbLayout.of(app);
      File(layout.arbFor('fr')).deleteSync();
      _writeReview(app, 'fr', _suggest('commonRetry', 'Réessayer'));

      final plan = planReviewApply(app: app, layout: layout, only: ['fr']);

      expect(plan.applied, isEmpty);
      expect(plan.skipped, isEmpty);
      expect(plan.writes, isEmpty);
    });

    test('leaves metadata and key order alone', () {
      final app = _appWith(
        de: {
          '@@locale': 'de',
          'commonRetry': 'Wiederholen',
          '@commonRetry': {
            'description': 'Retry button',
            'placeholders': <String, dynamic>{},
          },
          'commonCancel': 'Abbrechen',
        },
      );
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));
      final layout = ArbLayout.of(app);

      final plan = planReviewApply(app: app, layout: layout);
      File(
        layout.arbFor('de'),
      ).writeAsStringSync(plan.writes[layout.arbFor('de')]!);

      final written = File(layout.arbFor('de')).readAsStringSync();
      final decoded = jsonDecode(written) as Map<String, dynamic>;
      expect(decoded.keys.toList(), [
        '@@locale',
        'commonRetry',
        '@commonRetry',
        'commonCancel',
      ]);
      expect(decoded['@commonRetry'], {
        'description': 'Retry button',
        'placeholders': <String, dynamic>{},
      });
      expect(decoded['commonRetry'], 'Erneut versuchen');
      expect(written.endsWith('}\n'), isTrue);
    });
  });

  group('carina l10n review --apply', () {
    test('writes the merged ARB and reports it', () async {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));

      final run = await runCarina([
        'l10n',
        'review',
        '--apply',
        '--root',
        app.root,
      ]);

      expect(run.code, 0);
      final report = jsonDecode(run.out) as Map<String, Object?>;
      expect(report['appliedCount'], 1);
      expect(
        File(ArbLayout.of(app).arbFor('de')).readAsStringSync(),
        contains('Erneut versuchen'),
      );
    });

    test('reports nothing and writes nothing on a second run', () async {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));
      final arb = File(ArbLayout.of(app).arbFor('de'));

      await runCarina(['l10n', 'review', '--apply', '--root', app.root]);
      final afterFirst = arb.readAsBytesSync();
      final run = await runCarina([
        'l10n',
        'review',
        '--apply',
        '--root',
        app.root,
      ]);

      final report = jsonDecode(run.out) as Map<String, Object?>;
      expect(report['appliedCount'], 0);
      expect(report['skippedCount'], 0);
      expect(arb.readAsBytesSync(), afterFirst);
    });

    test('--only restricts both modes', () async {
      final app = _appWith();
      writeArb(p.join(app.root, 'lib', 'l10n', 'app_fr.arb'), {
        '@@locale': 'fr',
        'commonRetry': 'Recommencer',
      });
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));
      _writeReview(app, 'fr', _suggest('commonRetry', 'Réessayer'));
      final layout = ArbLayout.of(app);

      final summary = await runCarina([
        'l10n',
        'review',
        '--summary',
        '--only',
        'de',
        '--root',
        app.root,
      ]);
      final apply = await runCarina([
        'l10n',
        'review',
        '--apply',
        '--only',
        'fr',
        '--root',
        app.root,
      ]);

      expect(
        ((jsonDecode(summary.out) as Map<String, Object?>)['locales']!
                as List<Object?>)
            .length,
        1,
      );
      expect((jsonDecode(apply.out) as Map<String, Object?>)['applied'], [
        {'locale': 'fr', 'key': 'commonRetry'},
      ]);
      expect(
        File(layout.arbFor('de')).readAsStringSync(),
        contains('Wiederholen'),
      );
      expect(
        File(layout.arbFor('fr')).readAsStringSync(),
        contains('Réessayer'),
      );
    });

    test("carries the app's own nextStep", () async {
      final app = _appWith();
      _writeReview(app, 'de', _suggest('commonRetry', 'Erneut versuchen'));

      final run = await runCarina([
        'l10n',
        'review',
        '--apply',
        '--root',
        app.root,
      ]);

      expect(
        (jsonDecode(run.out) as Map<String, Object?>)['nextStep'],
        'regenerate AppLocalizations (VS Code does this on save) and re-run '
        'flutter test',
      );
    });

    test('--summary and --apply together are a usage error', () async {
      final app = writeL10nApp();

      await expectLater(
        runCarina([
          'l10n',
          'review',
          '--summary',
          '--apply',
          '--root',
          app.root,
        ]),
        throwsA(isA<UsageException>()),
      );
    });
  });
}
