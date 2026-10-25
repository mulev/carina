// The four behaviours fablum drives from one `SupportedFormat.all` literal,
// answered here by an injected registry instead. Each case asserts the answer
// each app gets today, from its own kind list — which is the evidence that
// carina can hold the machinery without holding the list.
import 'package:carina/items.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/donor_item_kinds.dart';

/// komiro's free-tier rule, supplied by the app. Carina ships no such list.
bool canImportForFree(ItemKind kind) => const {'epub', 'pdf'}.contains(kind.id);

void main() {
  group('consumer 1: the file picker asks for extensions', () {
    test('each app gets the extensions it declared', () {
      expect(fablumKinds.extensions, <String>[
        'epub',
        'pdf',
        'audiobook',
        'lcpa',
      ]);
      expect(komiroKinds.extensions, <String>['epub', 'pdf', 'cbz', 'divina']);
    });
  });

  group('consumer 2: the folder scanner asks for dotted extensions', () {
    test('fablum scans .audiobook and komiro does not', () {
      expect(fablumKinds.dottedExtensions, contains('.audiobook'));
      expect(komiroKinds.dottedExtensions, isNot(contains('.audiobook')));
    });

    test('komiro scans .cbz and fablum does not', () {
      expect(komiroKinds.dottedExtensions, contains('.cbz'));
      expect(fablumKinds.dottedExtensions, isNot(contains('.cbz')));
    });
  });

  group('consumer 3: the catalog asks what a MIME type is', () {
    test('a comic archive resolves for komiro and not for fablum', () {
      const comicZip = 'application/vnd.comicbook+zip';

      expect(fablumKinds.fromMimeType(comicZip), isNull);
      expect(komiroKinds.fromMimeType(comicZip), cbzKind);
    });

    test('the label comes from the kind, not from a casing rule', () {
      final kind = komiroKinds.fromMimeType('application/vnd.comicbook+zip');

      expect(kind?.displayName, 'CBZ');
      expect(fablumKinds.fromMimeType('application/pdf')?.displayName, 'PDF');
    });
  });

  group('consumer 4: the paywall asks whether a kind is free', () {
    test('the app supplies the predicate and carina holds no list', () {
      expect(canImportForFree(epubKind), isTrue);
      expect(canImportForFree(pdfKind), isTrue);
      expect(canImportForFree(cbzKind), isFalse);
      expect(canImportForFree(divinaKind), isFalse);
    });

    test('the same predicate runs over whichever registry is installed', () {
      expect(
        komiroKinds.kinds.where(canImportForFree).map((kind) => kind.id),
        <String>['epub', 'pdf'],
      );
      expect(gardenKinds.kinds.where(canImportForFree), isEmpty);
    });
  });

  test('a non-file app answers every file question with nothing', () {
    expect(gardenKinds.extensions, isEmpty);
    expect(gardenKinds.dottedExtensions, isEmpty);
    expect(gardenKinds.fromMimeType('application/pdf'), isNull);
    expect(gardenKinds.byId('succulent'), succulentKind);
  });
}
