// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Norwegian Bokmål (`nb`).
class CarinaLocalizationsNb extends CarinaLocalizations {
  CarinaLocalizationsNb([String locale = 'nb']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Noe gikk galt. Vennligst prøv igjen.';

  @override
  String get collectionActionEdit => 'Rediger detaljer';

  @override
  String get collectionFabOpenActions => 'Åpne legg-til-alternativer';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Frakoblet modus';

  @override
  String get collectionSearchHint => 'Søk';

  @override
  String get collectionSortTooltip => 'Sorter';

  @override
  String get commonDownloadFailedRetry =>
      'Nedlastingen mislyktes. Dobbelttrykk for å prøve igjen.';

  @override
  String get commonError => 'Feil';

  @override
  String get commonGotIt => 'Forstått';

  @override
  String get commonLoading => 'Laster...';

  @override
  String get commonRetry => 'Prøv igjen';

  @override
  String get commonUnknown => 'Ukjent';
}
