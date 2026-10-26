// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Croatian (`hr`).
class CarinaLocalizationsHr extends CarinaLocalizations {
  CarinaLocalizationsHr([String locale = 'hr']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Nešto je pošlo po krivu. Molimo pokušajte ponovno.';

  @override
  String get collectionActionEdit => 'Uredi detalje';

  @override
  String get collectionFabOpenActions => 'Otvori mogućnosti dodavanja';

  @override
  String get collectionFilterAll => 'Sve';

  @override
  String get collectionOfflineMode => 'Izvanmrežni način';

  @override
  String get collectionSearchHint => 'Pretraži';

  @override
  String get collectionSortTooltip => 'Sortiraj';

  @override
  String get commonDownloadFailedRetry =>
      'Preuzimanje nije uspjelo. Dvaput dodirnite za ponovni pokušaj.';

  @override
  String get commonError => 'Pogreška';

  @override
  String get commonGotIt => 'U redu';

  @override
  String get commonLoading => 'Učitavanje...';

  @override
  String get commonRetry => 'Pokušaj ponovo';

  @override
  String get commonUnknown => 'Nepoznato';
}
