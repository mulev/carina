// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Czech (`cs`).
class CarinaLocalizationsCs extends CarinaLocalizations {
  CarinaLocalizationsCs([String locale = 'cs']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Něco se pokazilo. Prosím zkuste to znovu.';

  @override
  String get collectionActionEdit => 'Upravit detaily';

  @override
  String get collectionFabOpenActions => 'Otevřít možnosti přidání';

  @override
  String get collectionFilterAll => 'Vše';

  @override
  String get collectionOfflineMode => 'Offline režim';

  @override
  String get collectionSearchHint => 'Hledat';

  @override
  String get collectionSortTooltip => 'Seřadit';

  @override
  String get commonDownloadFailedRetry =>
      'Stažení se nezdařilo. Dvojitým klepnutím to zkuste znovu.';

  @override
  String get commonError => 'Chyba';

  @override
  String get commonGotIt => 'Rozumím';

  @override
  String get commonLoading => 'Načítání...';

  @override
  String get commonRetry => 'Zkusit znovu';

  @override
  String get commonUnknown => 'Neznámý';
}
