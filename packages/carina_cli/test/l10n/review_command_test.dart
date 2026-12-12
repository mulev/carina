import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../helpers/sample_app.dart';
import 'l10n_app.dart';

/// Runs the CLI the way `bin/carina.dart` does, including the one place it
/// turns a usage error into an exit code.
Future<({int code, String out})> _runReview(List<String> args) async {
  try {
    return await runCarina(args);
  } on UsageException {
    return (code: 64, out: '');
  }
}

void main() {
  group('carina l10n review', () {
    test('--list reports every locale as pending', () async {
      final app = writeL10nApp();
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--root',
        app.root,
      ]);
      expect(run.code, 0);
      final report = jsonDecode(run.out) as Map<String, dynamic>;
      expect(report['pending'], ['de', 'fr']);
      expect(report['pendingCount'], 2);
      expect(report['doneCount'], 0);
    });

    test('--list marks a reviewed locale done', () async {
      final app = writeL10nApp();
      writeAppFile(app.l10nReviewFor('de'), '{}');
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--root',
        app.root,
      ]);
      final report = jsonDecode(run.out) as Map<String, dynamic>;
      expect(report['done'], ['de']);
      expect(report['pending'], ['fr']);
    });

    test('--list --force treats it as pending again', () async {
      final app = writeL10nApp();
      writeAppFile(app.l10nReviewFor('de'), '{}');
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--force',
        '--root',
        app.root,
      ]);
      final report = jsonDecode(run.out) as Map<String, dynamic>;
      expect(report['pendingCount'], 2);
      expect(report['doneCount'], 0);
    });

    test('--only filters and keeps its order', () async {
      final app = writeL10nApp();
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--only',
        'fr,de',
        '--root',
        app.root,
      ]);
      final report = jsonDecode(run.out) as Map<String, dynamic>;
      expect(report['pending'], ['fr', 'de']);
    });

    test('--only "de," leaves stdout parseable', () async {
      final app = writeL10nApp();
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--only',
        'de,',
        '--root',
        app.root,
      ]);
      expect(run.code, 0);
      final report = jsonDecode(run.out) as Map<String, dynamic>;
      expect(report['pending'], ['de']);
    });

    test('--list creates no reviews directory', () async {
      final app = writeL10nApp();
      await _runReview(['l10n', 'review', '--list', '--root', app.root]);
      expect(Directory(p.join(app.root, 'l10n_reviews')).existsSync(), isFalse);
    });

    test(
      '--prompt prints the brief and creates the reviews directory',
      () async {
        final app = writeL10nApp();
        final run = await _runReview([
          'l10n',
          'review',
          '--prompt',
          'de',
          '--root',
          app.root,
        ]);
        expect(run.code, 0);
        expect(run.out, contains('<role>'));
        expect(run.out, endsWith('Begin.\n'));
        expect(run.out, contains(p.join(app.root, 'l10n_reviews', 'de.json')));
        expect(
          Directory(p.join(app.root, 'l10n_reviews')).existsSync(),
          isTrue,
        );
      },
    );

    test(
      '--prompt exits 1 and prints nothing when the ARB is missing',
      () async {
        final app = writeL10nApp();
        final run = await _runReview([
          'l10n',
          'review',
          '--prompt',
          'xx',
          '--root',
          app.root,
        ]);
        expect(run.code, 1);
        expect(run.out, isEmpty);
        expect(
          Directory(p.join(app.root, 'l10n_reviews')).existsSync(),
          isFalse,
        );
      },
    );

    test('--prompt exits 1 for a locale with no language name', () async {
      final app = writeL10nApp();
      writeAppFile(p.join(app.root, 'lib', 'l10n', 'app_tlh.arb'), deArb);
      final run = await _runReview([
        'l10n',
        'review',
        '--prompt',
        'tlh',
        '--root',
        app.root,
      ]);
      expect(run.code, 1);
      expect(run.out, isEmpty);
    });

    test('--list and --prompt together are a usage error', () async {
      final app = writeL10nApp();
      final run = await _runReview([
        'l10n',
        'review',
        '--list',
        '--prompt',
        'de',
        '--root',
        app.root,
      ]);
      expect(run.code, 64);
    });

    test('no mode flag is a usage error', () async {
      final app = writeL10nApp();
      final run = await _runReview(['l10n', 'review', '--root', app.root]);
      expect(run.code, 64);
    });

    test('--help lists all four flags', () async {
      final run = await _runReview(['l10n', 'review', '--help']);
      expect(run.out, contains('--list'));
      expect(run.out, contains('--prompt'));
      expect(run.out, contains('--only'));
      expect(run.out, contains('--force'));
    });
  });
}
