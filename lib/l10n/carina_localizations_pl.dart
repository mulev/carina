// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class CarinaLocalizationsPl extends CarinaLocalizations {
  CarinaLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Dodaj mimo to';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otwórz \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ten element pasuje do jednego, który już masz w swojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ten element jest już w Twojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ten element być może jest już w Twojej kolekcji.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Już w Twojej kolekcji';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nieobsługiwana';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Włącz uprawnienie do pamięci w ustawieniach';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Uprawnienie do pamięci jest wymagane do dodawania elementów';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Coś poszło nie tak. Spróbuj ponownie.';

  @override
  String get collectionActionEdit => 'Edytuj szczegóły';

  @override
  String get collectionFabOpenActions => 'Otwórz opcje dodawania';

  @override
  String get collectionFilterAll => 'Wszystkie';

  @override
  String get collectionOfflineMode => 'Tryb offline';

  @override
  String get collectionSearchHint => 'Szukaj';

  @override
  String get collectionSortTooltip => 'Sortuj';

  @override
  String get commonDownloadFailedRetry =>
      'Pobieranie nie powiodło się. Dotknij dwukrotnie, aby spróbować ponownie.';

  @override
  String get commonError => 'Błąd';

  @override
  String get commonGotIt => 'Rozumiem';

  @override
  String get commonLoading => 'Ładowanie...';

  @override
  String get commonRetry => 'Spróbuj ponownie';

  @override
  String get commonUnknown => 'Nieznany';
}
