// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class CarinaLocalizationsIt extends CarinaLocalizations {
  CarinaLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Aggiungi comunque';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Apri \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Questo elemento corrisponde a uno già presente nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Questo elemento è già nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Questo elemento potrebbe essere già nella tua collezione.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Già nella tua collezione';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Piattaforma non supportata';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Abilita l\'autorizzazione all\'archiviazione nelle impostazioni';

  @override
  String get acquisitionPermissionStorageRequired =>
      'È necessaria l\'autorizzazione all\'archiviazione per aggiungere elementi';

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
