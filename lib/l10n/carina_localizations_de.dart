// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class CarinaLocalizationsDe extends CarinaLocalizations {
  CarinaLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Trotzdem hinzufügen';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Öffne \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dieses Element entspricht einem bereits in deiner Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dieses Element befindet sich bereits in deiner Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dieses Element könnte sich bereits in deiner Sammlung befinden.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Bereits in deiner Sammlung';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattform nicht unterstützt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Bitte aktivieren Sie den Speicherzugriff in den Einstellungen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Speicherzugriff ist erforderlich, um Elemente hinzuzufügen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Etwas ist schiefgelaufen. Bitte versuche es erneut.';

  @override
  String get collectionActionEdit => 'Details bearbeiten';

  @override
  String get collectionFabOpenActions => 'Hinzufügen-Optionen öffnen';

  @override
  String get collectionFilterAll => 'Alle';

  @override
  String get collectionOfflineMode => 'Offline-Modus';

  @override
  String get collectionSearchHint => 'Suchen';

  @override
  String get collectionSortTooltip => 'Sortieren';

  @override
  String get commonDownloadFailedRetry =>
      'Download fehlgeschlagen. Zum Wiederholen doppeltippen.';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonGotIt => 'Verstanden';

  @override
  String get commonLoading => 'Wird geladen…';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonUnknown => 'Unbekannt';
}
