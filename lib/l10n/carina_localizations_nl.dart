// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class CarinaLocalizationsNl extends CarinaLocalizations {
  CarinaLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Er is iets misgegaan. Probeer het opnieuw.';

  @override
  String get collectionActionEdit => 'Details bewerken';

  @override
  String get collectionFabOpenActions => 'Toevoegopties openen';

  @override
  String get collectionFilterAll => 'Alles';

  @override
  String get collectionOfflineMode => 'Offlinemodus';

  @override
  String get collectionSearchHint => 'Zoeken';

  @override
  String get collectionSortTooltip => 'Sorteren';

  @override
  String get commonDownloadFailedRetry =>
      'Downloaden mislukt. Dubbeltik om het opnieuw te proberen.';

  @override
  String get commonError => 'Fout';

  @override
  String get commonGotIt => 'Begrepen';

  @override
  String get commonLoading => 'Laden...';

  @override
  String get commonRetry => 'Opnieuw proberen';

  @override
  String get commonUnknown => 'Onbekend';
}
