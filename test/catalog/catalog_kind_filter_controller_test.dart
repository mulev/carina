// Ported from fablum's
// test/features/opds/controllers/opds_type_filter_controller_test.dart. The
// donor's `any` sentinel becomes null, and the values are the app's declared
// kinds rather than an enum carina ships.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';

void main() {
  test('an unanswered pill has no kind at all', () {
    expect(CatalogKindFilterController().selected, isNull);
  });

  test('opens on the kind it was given', () {
    expect(CatalogKindFilterController(initial: pdfKind).selected, pdfKind);
  });

  test('setKind updates the answer and notifies', () {
    final controller = CatalogKindFilterController();
    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..setKind(audiobookKind);
    expect(controller.selected, audiobookKind);
    expect(notified, 1);
  });

  test('setting the answer it already holds notifies nothing', () {
    final controller = CatalogKindFilterController(initial: epubKind);
    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..setKind(epubKind);
    expect(notified, 0);
  });

  test('dropping the answer puts it back to unanswered', () {
    final controller = CatalogKindFilterController(initial: epubKind)
      ..setKind(null);
    expect(controller.selected, isNull);
  });
}
