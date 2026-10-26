// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class CarinaLocalizationsSk extends CarinaLocalizations {
  CarinaLocalizationsSk([String locale = 'sk']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Pridať aj tak';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Otvoriť \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Táto položka zodpovedá jednej, ktorú už máte vo svojej zbierke.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Táto položka sa už nachádza vo vašej zbierke.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Táto položka sa možno už nachádza vo vašej zbierke.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Už vo vašej zbierke';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nie je podporovaná';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Povoľte prístup k úložisku v nastaveniach';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Na pridávanie položiek je potrebný prístup k úložisku';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Niečo sa pokazilo. Skúste to prosím znova.';

  @override
  String get collectionActionEdit => 'Upraviť podrobnosti';

  @override
  String get collectionFabOpenActions => 'Otvoriť možnosti pridania';

  @override
  String get collectionFilterAll => 'Všetky';

  @override
  String get collectionOfflineMode => 'Offline režim';

  @override
  String get collectionSearchHint => 'Hľadať';

  @override
  String get collectionSortTooltip => 'Zoradiť';

  @override
  String get commonDownloadFailedRetry =>
      'Sťahovanie zlyhalo. Dvojitým ťuknutím to skúste znova.';

  @override
  String get commonError => 'Chyba';

  @override
  String get commonGotIt => 'Rozumiem';

  @override
  String get commonLoading => 'Načítavanie...';

  @override
  String get commonRetry => 'Skúsiť znova';

  @override
  String get commonUnknown => 'Neznámy';
}
