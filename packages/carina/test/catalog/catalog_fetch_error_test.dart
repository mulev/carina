// Ported whole from fablum's
// test/features/opds/models/opds_fetch_error_test.dart.
import 'package:carina/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fromStatus', () {
    const url = 'https://source.test/front';
    const endings = <int, Type>{
      401: CatalogSignInRequiredError,
      403: CatalogRefusedError,
      404: CatalogGoneError,
      410: CatalogGoneError,
      400: CatalogRefusedError,
      405: CatalogRefusedError,
      429: CatalogBusyError,
      500: CatalogBusyError,
      503: CatalogBusyError,
    };

    for (final entry in endings.entries) {
      test('${entry.key} is ${entry.value}', () {
        expect(
          CatalogFetchError.fromStatus(entry.key, url).runtimeType,
          entry.value,
        );
      });
    }
  });

  test('host is the machine that answered', () {
    const error = CatalogBusyError('https://source.test/front?query=l.fr');
    expect(error.host, 'source.test');
    expect(error.url, 'https://source.test/front?query=l.fr');
  });

  test('every ending is a CatalogFetchError and an Exception', () {
    const errors = <CatalogFetchError>[
      CatalogBusyError('/a'),
      CatalogRefusedError('/a'),
      CatalogGoneError('/a'),
      CatalogSignInRequiredError('/a'),
      CatalogUnreadableResponseError('/a'),
      CatalogNetworkError('/a'),
    ];
    for (final error in errors) {
      expect(error, isA<Exception>());
    }
    expect(errors, hasLength(6));
  });
}
