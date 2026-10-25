import 'package:carina/utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StringSimilarity', () {
    group('titleScore', () {
      test('exact match returns 1.0', () {
        expect(StringSimilarity.titleScore('Flutter', 'Flutter'), 1.0);
      });
      test('case is ignored', () {
        expect(StringSimilarity.titleScore('Flutter', 'FLUTTER'), 1.0);
      });
      test('completely different strings return < 0.3', () {
        expect(
          StringSimilarity.titleScore('ABCDEFGH', 'XYZWVUQP'),
          lessThan(0.3),
        );
      });
      test('one character off returns > 0.9', () {
        // 'Frankenstein' vs 'Xrankenstein': edit distance 1, length 12 → 11/12
        // ≈ 0.917. ('Frankenstien' is a 2-char swap, so distance 2.)
        expect(
          StringSimilarity.titleScore('Frankenstein', 'Xrankenstein'),
          greaterThan(0.9),
        );
      });
      test('empty strings return 1.0', () {
        expect(StringSimilarity.titleScore('', ''), 1.0);
      });
      test('subtitle after semicolon is stripped before comparison', () {
        // "Frankenstein; or, the modern prometheus" → "frankenstein"
        expect(
          StringSimilarity.titleScore(
            'Frankenstein; or, the modern prometheus',
            'Frankenstein',
          ),
          1.0,
        );
      });
      test('subtitle after colon is stripped before comparison', () {
        expect(
          StringSimilarity.titleScore('Moby Dick: The Whale', 'Moby Dick'),
          1.0,
        );
      });
    });

    group('normalizeTitle', () {
      test('strips semicolon subtitle', () {
        expect(
          StringSimilarity.normalizeTitle(
            'Frankenstein; or, the modern prometheus',
          ),
          'frankenstein',
        );
      });
      test('strips colon subtitle', () {
        expect(
          StringSimilarity.normalizeTitle('Moby Dick: The Whale'),
          'moby dick',
        );
      });
      test('lowercases and trims', () {
        expect(
          StringSimilarity.normalizeTitle('  Wuthering Heights  '),
          'wuthering heights',
        );
      });
      test('no subtitle returns lowercased title', () {
        expect(
          StringSimilarity.normalizeTitle('Wuthering Heights'),
          'wuthering heights',
        );
      });
    });

    group('subtitleScore', () {
      test('both null returns 1.0', () {
        expect(StringSimilarity.subtitleScore(null, null), 1.0);
      });
      test('one null returns 0.0', () {
        expect(StringSimilarity.subtitleScore('Mary Shelley', null), 0.0);
        expect(StringSimilarity.subtitleScore(null, 'Mary Shelley'), 0.0);
      });
      test('same string returns 1.0', () {
        expect(
          StringSimilarity.subtitleScore('Jane Austen', 'Jane Austen'),
          1.0,
        );
      });
      test('Mary Shelley vs Mary Wollstonecraft Shelley returns > 0.7', () {
        expect(
          StringSimilarity.subtitleScore(
            'Mary Shelley',
            'Mary Wollstonecraft Shelley',
          ),
          greaterThan(0.7),
        );
      });
      test('case is ignored', () {
        expect(
          StringSimilarity.subtitleScore('jane austen', 'JANE AUSTEN'),
          1.0,
        );
      });
    });

    group('combined', () {
      test('exact title + exact subtitle returns 1.0', () {
        expect(
          StringSimilarity.combined(
            'Pride and Prejudice',
            'Pride and Prejudice',
            'Jane Austen',
            'Jane Austen',
          ),
          1.0,
        );
      });
      test('exact title + both subtitles null returns 1.0', () {
        // subtitleScore(null, null) = 1.0, so combined = 0.6 + 0.4 = 1.0:
        // a missing subtitle on both sides is not evidence against a match.
        expect(
          StringSimilarity.combined(
            'Pride and Prejudice',
            'Pride and Prejudice',
            null,
            null,
          ),
          closeTo(1.0, 0.001),
        );
      });
      test('completely different title and subtitle returns < 0.65', () {
        expect(
          StringSimilarity.combined(
            'ABCDEFGHIJ',
            'XYZWVUQRST',
            'ABCDE',
            'XYZWV',
          ),
          lessThan(0.65),
        );
      });
    });
  });

  group('StringSimilarityConfig', () {
    test('highConfidenceThreshold default is 0.85', () {
      expect(StringSimilarityConfig.highConfidenceThreshold, 0.85);
    });
    test('lowConfidenceThreshold default is 0.65', () {
      expect(StringSimilarityConfig.lowConfidenceThreshold, 0.65);
    });
    test('fields are mutable', () {
      final original = StringSimilarityConfig.highConfidenceThreshold;
      StringSimilarityConfig.highConfidenceThreshold = 0.9;
      expect(StringSimilarityConfig.highConfidenceThreshold, 0.9);
      StringSimilarityConfig.highConfidenceThreshold = original;
    });
  });
}
