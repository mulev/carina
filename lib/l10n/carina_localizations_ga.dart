// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Irish (`ga`).
class CarinaLocalizationsGa extends CarinaLocalizations {
  CarinaLocalizationsGa([String locale = 'ga']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Cuir leis mar sin féin';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Oscail \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Meaitseálann an mhír seo ceann atá i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Tá an mhír seo i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'B\'fhéidir go bhfuil an mhír seo i do bhailiúchán cheana féin.';

  @override
  String get acquisitionDuplicateSheetTitle =>
      'Tá sé i do bhailiúchán cheana féin';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Ardán nach dtacaítear leis';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Cumasaigh cead stórála sna socruithe le do thoil';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Tá cead stórála ag teastáil chun míreanna a chur leis';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Chuaigh rud éigin mícheart. Bain triail as arís.';

  @override
  String get collectionActionEdit => 'Cuir in eagar sonraí';

  @override
  String get collectionFabOpenActions => 'Oscail roghanna cur leis';

  @override
  String get collectionFilterAll => 'Gach';

  @override
  String get collectionOfflineMode => 'Mód as líne';

  @override
  String get collectionSearchHint => 'Cuardaigh';

  @override
  String get collectionSortTooltip => 'Sórtáil';

  @override
  String get commonDownloadFailedRetry =>
      'Theip ar an íoslódáil. Tapáil faoi dhó chun triail eile a bhaint as.';

  @override
  String get commonError => 'Earráid';

  @override
  String get commonGotIt => 'Tuigim';

  @override
  String get commonLoading => 'Ag lódáil...';

  @override
  String get commonRetry => 'Athiarracht';

  @override
  String get commonUnknown => 'Anaithnid';
}
