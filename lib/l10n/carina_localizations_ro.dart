// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Romanian Moldavian Moldovan (`ro`).
class CarinaLocalizationsRo extends CarinaLocalizations {
  CarinaLocalizationsRo([String locale = 'ro']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Adaugă oricum';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Deschide \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Acest element corespunde unuia deja existent în colecția ta.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Acest element este deja în colecția ta.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Acest element ar putea fi deja în colecția ta.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Deja în colecția ta';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platformă neacceptată';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Activează permisiunea de stocare în setări';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Permisiunea de stocare este necesară pentru a adăuga elemente';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Ceva a mers prost. Te rog încearcă din nou.';

  @override
  String get collectionActionEdit => 'Editează detalii';

  @override
  String get collectionFabOpenActions => 'Deschide opțiunile de adăugare';

  @override
  String get collectionFilterAll => 'Toate';

  @override
  String get collectionOfflineMode => 'Mod offline';

  @override
  String get collectionSearchHint => 'Caută';

  @override
  String get collectionSortTooltip => 'Sortare';

  @override
  String get commonDownloadFailedRetry =>
      'Descărcarea a eșuat. Atinge de două ori pentru a reîncerca.';

  @override
  String get commonError => 'Eroare';

  @override
  String get commonGotIt => 'Am înțeles';

  @override
  String get commonLoading => 'Se încarcă...';

  @override
  String get commonRetry => 'Reîncearcă';

  @override
  String get commonUnknown => 'Necunoscut';
}
