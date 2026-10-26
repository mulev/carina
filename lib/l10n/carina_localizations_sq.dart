// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Albanian (`sq`).
class CarinaLocalizationsSq extends CarinaLocalizations {
  CarinaLocalizationsSq([String locale = 'sq']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Shto gjithsesi';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Hap \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ky element përputhet me një që ekziston tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ky element është tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ky element mund të jetë tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Tashmë në koleksionin tuaj';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nuk mbështetet';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ju lutemi aktivizoni lejen e ruajtjes në cilësimet';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Leja e ruajtjes kërkohet për të shtuar elemente';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Diçka shkoi keq. Ju lutem provoni përsëri.';

  @override
  String get collectionActionEdit => 'Ndrysho detajet';

  @override
  String get collectionFabOpenActions => 'Hap opsionet e shtimit';

  @override
  String get collectionFilterAll => 'Të gjitha';

  @override
  String get collectionOfflineMode => 'Jashtë linje';

  @override
  String get collectionSearchHint => 'Kërko';

  @override
  String get collectionSortTooltip => 'Rendit';

  @override
  String get commonDownloadFailedRetry =>
      'Shkarkimi dështoi. Trokitni dy herë për të riprovuar.';

  @override
  String get commonError => 'Gabim';

  @override
  String get commonGotIt => 'E kuptova';

  @override
  String get commonLoading => 'Po ngarkohet...';

  @override
  String get commonRetry => 'Provo përsëri';

  @override
  String get commonUnknown => 'I panjohur';
}
