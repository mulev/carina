import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Currency symbols: `$ € £ ¥ ₹ ₺ ₽ ₩ ₪ ฿` and the rest of Unicode's `Sc`
/// class.
final RegExp _symbolCurrency = RegExp(r'\p{Sc}', unicode: true);

/// The markets whose prices print a word instead of a symbol, anchored on the
/// digit so ordinary prose never matches.
///
/// `\b` is useless here: after a non-ASCII letter it never fires, so
/// "19,99 zł", "249 Kč" and "9,99 лв" slipped straight through the first
/// version. The boundary is a negative letter lookahead instead.
///
/// `din` is the one token that is also an ordinary word: Romanian's counter
/// reads "4 din 5 cărți", and the Serbian dinar is spelled the same. No regex
/// over the digits can separate them, so the ambiguity is settled by the
/// language the loop is photographing — Romanian drops `din`, every other
/// locale keeps it. Romania prices in lei, which stays in both lists, so
/// Romanian loses no coverage.
final RegExp _wordCurrency = RegExp(
  r'\d[\s\u00a0]?(?:zł|Kč|kr|Ft|lei|лв|din)(?!\p{L})',
  caseSensitive: false,
  unicode: true,
);

/// The same list without `din`, for Romanian only.
final RegExp _wordCurrencyRo = RegExp(
  r'\d[\s\u00a0]?(?:zł|Kč|kr|Ft|lei|лв)(?!\p{L})',
  caseSensitive: false,
  unicode: true,
);

/// Fails a capture rather than saving a picture a store may reject.
///
/// Run after `arrange` and before the host photographs. Throw to fail the
/// run; a guard that cannot decide must throw rather than pass quietly.
typedef ShotGuard =
    void Function(WidgetTester tester, String shotId, String languageCode);

/// The guards that are store policy rather than app policy.
///
/// Carina ships the mechanism and these two forms. Everything that depends on
/// what the app shows — a source name, a test account, a build tag — is the
/// app's own list, passed to [noVisibleText].
abstract final class ShotGuards {
  /// Fails when any visible text looks like a price.
  ///
  /// Store listings are localised per market and a price in the wrong
  /// currency is a rejection, so no screenshot carries one.
  static ShotGuard noVisiblePrice() => (tester, shotId, languageCode) {
    final words = languageCode == 'ro' ? _wordCurrencyRo : _wordCurrency;
    for (final text in _visibleText(tester)) {
      if (_symbolCurrency.hasMatch(text) || words.hasMatch(text)) {
        fail('$shotId shows a price: "$text"');
      }
    }
  };

  /// Fails when any visible text contains one of [needles], in any case.
  static ShotGuard noVisibleText(List<String> needles) =>
      (tester, shotId, languageCode) {
        for (final text in _visibleText(tester)) {
          final lowered = text.toLowerCase();
          for (final needle in needles) {
            if (lowered.contains(needle.toLowerCase())) {
              fail('$shotId shows "$needle" in "$text"');
            }
          }
        }
      };
}

/// Every string the screen is currently drawing.
Iterable<String> _visibleText(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((widget) => widget.text.toPlainText());
