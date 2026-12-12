// Ported whole from fablum's
// test/features/opds/controllers/opds_language_filter_controller_test.dart.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an unanswered pill has no language at all', () {
    expect(CatalogLanguageFilterController().languageCode, isNull);
  });

  test('opens on the code it was given', () {
    expect(
      CatalogLanguageFilterController(initialCode: 'fr').languageCode,
      'fr',
    );
  });

  test('setLanguage updates the answer and notifies', () {
    final controller = CatalogLanguageFilterController();
    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..setLanguage('nl');
    expect(controller.languageCode, 'nl');
    expect(notified, 1);
  });

  test('setting the answer it already holds notifies nothing', () {
    final controller = CatalogLanguageFilterController(initialCode: 'nl');
    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..setLanguage('nl');
    expect(notified, 0);
  });

  test('dropping the answer puts it back to unanswered', () {
    final controller = CatalogLanguageFilterController(initialCode: 'nl')
      ..setLanguage(null);
    expect(controller.languageCode, isNull);
  });
}
