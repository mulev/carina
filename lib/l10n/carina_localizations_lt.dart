// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Lithuanian (`lt`).
class CarinaLocalizationsLt extends CarinaLocalizations {
  CarinaLocalizationsLt([String locale = 'lt']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Kažkas nutiko. Prašome bandyti dar kartą.';

  @override
  String get collectionActionEdit => 'Redaguoti informaciją';

  @override
  String get collectionFabOpenActions => 'Atidaryti pridėjimo parinktis';

  @override
  String get collectionFilterAll => 'Visi';

  @override
  String get collectionOfflineMode => 'Atjungties būsena';

  @override
  String get collectionSearchHint => 'Ieškoti';

  @override
  String get collectionSortTooltip => 'Rikiuoti';

  @override
  String get commonDownloadFailedRetry =>
      'Nepavyko atsisiųsti. Bakstelėkite dukart, kad bandytumėte dar kartą.';

  @override
  String get commonError => 'Klaida';

  @override
  String get commonGotIt => 'Supratau';

  @override
  String get commonLoading => 'Kraunama...';

  @override
  String get commonRetry => 'Bandyti dar kartą';

  @override
  String get commonUnknown => 'Nežinoma';
}
