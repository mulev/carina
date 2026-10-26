// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bosnian (`bs`).
class CarinaLocalizationsBs extends CarinaLocalizations {
  CarinaLocalizationsBs([String locale = 'bs']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Nešto je pošlo po krivu. Molimo pokušajte ponovo.';

  @override
  String get collectionActionEdit => 'Uredi detalje';

  @override
  String get collectionFabOpenActions => 'Otvori opcije dodavanja';

  @override
  String get collectionFilterAll => 'Sve';

  @override
  String get collectionOfflineMode => 'Van mreže';

  @override
  String get collectionSearchHint => 'Traži';

  @override
  String get collectionSortTooltip => 'Sortiraj';

  @override
  String get commonDownloadFailedRetry =>
      'Preuzimanje nije uspjelo. Dvaput dodirnite za ponovni pokušaj.';

  @override
  String get commonError => 'Greška';

  @override
  String get commonGotIt => 'U redu';

  @override
  String get commonLoading => 'Učitavanje...';

  @override
  String get commonRetry => 'Pokušaj ponovo';

  @override
  String get commonUnknown => 'Nepoznato';
}
