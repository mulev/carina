// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class CarinaLocalizationsIt extends CarinaLocalizations {
  CarinaLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Qualcosa è andato storto. Riprova.';

  @override
  String get collectionActionEdit => 'Modifica dettagli';

  @override
  String get collectionFabOpenActions => 'Apri opzioni di aggiunta';

  @override
  String get collectionFilterAll => 'Tutto';

  @override
  String get collectionOfflineMode => 'Modalità offline';

  @override
  String get collectionSearchHint => 'Cerca';

  @override
  String get collectionSortTooltip => 'Ordina';

  @override
  String get commonDownloadFailedRetry =>
      'Download non riuscito. Tocca due volte per riprovare.';

  @override
  String get commonError => 'Errore';

  @override
  String get commonGotIt => 'Ho capito';

  @override
  String get commonLoading => 'Caricamento...';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonUnknown => 'Sconosciuto';
}
