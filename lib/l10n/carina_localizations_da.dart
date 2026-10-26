// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Danish (`da`).
class CarinaLocalizationsDa extends CarinaLocalizations {
  CarinaLocalizationsDa([String locale = 'da']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Noget gik galt. Prøv venligst igen.';

  @override
  String get collectionActionEdit => 'Rediger detaljer';

  @override
  String get collectionFabOpenActions => 'Åbn tilføjelsesindstillinger';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Offlinetilstand';

  @override
  String get collectionSearchHint => 'Søg';

  @override
  String get collectionSortTooltip => 'Sortér';

  @override
  String get commonDownloadFailedRetry =>
      'Download mislykkedes. Tryk to gange for at prøve igen.';

  @override
  String get commonError => 'Fejl';

  @override
  String get commonGotIt => 'Forstået';

  @override
  String get commonLoading => 'Indlæser...';

  @override
  String get commonRetry => 'Prøv igen';

  @override
  String get commonUnknown => 'Ukendt';
}
