// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovak (`sk`).
class CarinaLocalizationsSk extends CarinaLocalizations {
  CarinaLocalizationsSk([String locale = 'sk']) : super(locale);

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
