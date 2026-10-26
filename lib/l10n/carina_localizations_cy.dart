// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Welsh (`cy`).
class CarinaLocalizationsCy extends CarinaLocalizations {
  CarinaLocalizationsCy([String locale = 'cy']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Ychwanegu beth bynnag';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Agor \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Mae\'r eitem hon yn cyfateb i un sydd eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Mae\'r eitem hon eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Efallai bod yr eitem hon eisoes yn eich casgliad.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Eisoes yn eich casgliad';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Nid yw\'r platfform yn cael ei gefnogi';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Galluogwch ganiatâd storio yn y gosodiadau os gwelwch yn dda';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Mae angen caniatâd storio i ychwanegu eitemau';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Aeth rhywbeth o\'i le. Ceisiwch eto.';

  @override
  String get collectionActionEdit => 'Golygu manylion';

  @override
  String get collectionFabOpenActions => 'Agor opsiynau ychwanegu';

  @override
  String get collectionFilterAll => 'Pob';

  @override
  String get collectionOfflineMode => 'Modd oddi ar-lein';

  @override
  String get collectionSearchHint => 'Chwilio';

  @override
  String get collectionSortTooltip => 'Trefnu';

  @override
  String get commonDownloadFailedRetry =>
      'Methodd y llwytho i lawr. Tapiwch ddwywaith i ailgeisio.';

  @override
  String get commonError => 'Gwall';

  @override
  String get commonGotIt => 'Iawn';

  @override
  String get commonLoading => 'Yn llwytho...';

  @override
  String get commonRetry => 'Ceisio eto';

  @override
  String get commonUnknown => 'Anhysbys';
}
