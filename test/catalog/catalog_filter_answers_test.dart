// Ported whole from fablum's
// test/features/opds/state/catalog_filter_answers_test.dart. The donor's
// `OpdsContentType.any` sentinel becomes a null kind, which is what "the pill
// is unanswered" says without a value carina would have to declare.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';

void main() {
  test('both pills open unanswered', () {
    const answers = CatalogFilterAnswers.unanswered;
    expect(answers.languageCode, isNull);
    expect(answers.kind, isNull);
    expect(answers.bothAnswered, isFalse);
    expect(answers.lastNarrowed, CatalogFilterNarrowing.none);
  });

  test('the answer given last is the one that narrowed last', () {
    final languageThenKind = CatalogFilterAnswers.unanswered
        .withLanguage('fr')
        .withKind(epubKind);
    expect(languageThenKind.lastNarrowed, CatalogFilterNarrowing.kind);
    expect(languageThenKind.bothAnswered, isTrue);

    final kindThenLanguage = CatalogFilterAnswers.unanswered
        .withKind(epubKind)
        .withLanguage('fr');
    expect(kindThenLanguage.lastNarrowed, CatalogFilterNarrowing.language);
  });

  test('dropping one leaves the other standing as the last narrowing', () {
    final both = CatalogFilterAnswers.unanswered
        .withLanguage('fr')
        .withKind(epubKind);

    final noLanguage = both.withoutLanguage();
    expect(noLanguage.languageCode, isNull);
    expect(noLanguage.kind, epubKind);
    expect(noLanguage.lastNarrowed, CatalogFilterNarrowing.kind);

    final noKind = both.withoutKind();
    expect(noKind.kind, isNull);
    expect(noKind.languageCode, 'fr');
    expect(noKind.lastNarrowed, CatalogFilterNarrowing.language);
  });

  test('dropping both is the state a source opens in', () {
    final dropped = CatalogFilterAnswers.unanswered
        .withLanguage('fr')
        .withKind(epubKind)
        .withoutLanguage()
        .withoutKind();
    expect(dropped.lastNarrowed, CatalogFilterNarrowing.none);
    expect(dropped.bothAnswered, isFalse);
  });
}
