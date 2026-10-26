// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Luxembourgish Letzeburgesch (`lb`).
class CarinaLocalizationsLb extends CarinaLocalizations {
  CarinaLocalizationsLb([String locale = 'lb']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Aweideren';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" opmaachen';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dëst Element entsprécht engem deen scho an Ärer Sammlung ass.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dëst Element ass schon an Ärer Sammlung.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dëst Element ass vläicht schon an Ärer Sammlung.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Scho an Ärer Sammlung';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plattform net ënnerstëtzt';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Aktivéiert d\'Späichererlabnis an de Astellungen';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Späichererlabnis ass néideg fir Elementer dobäizesëtzen';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Eppes ass schief gaangen. Wann ech glift nees probéieren.';

  @override
  String get collectionActionEdit => 'Detailer änneren';

  @override
  String get collectionFabOpenActions => 'Dobäisetz-Optiounen opmaachen';

  @override
  String get collectionFilterAll => 'All';

  @override
  String get collectionOfflineMode => 'Offline-Modus';

  @override
  String get collectionSearchHint => 'Sichen';

  @override
  String get collectionSortTooltip => 'Zortéieren';

  @override
  String get commonDownloadFailedRetry =>
      'Download feelgeschloen. Zweemol tippen fir et nach eng Kéier ze probéieren.';

  @override
  String get commonError => 'Feeler';

  @override
  String get commonGotIt => 'Verstanen';

  @override
  String get commonLoading => 'Lueden...';

  @override
  String get commonRetry => 'Nach eng Kéier probéieren';

  @override
  String get commonUnknown => 'Onbekannt';
}
