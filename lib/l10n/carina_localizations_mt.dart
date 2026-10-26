// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Maltese (`mt`).
class CarinaLocalizationsMt extends CarinaLocalizations {
  CarinaLocalizationsMt([String locale = 'mt']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Żid xorta waħda';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Iftaħ \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dan l-oġġett jaqbel ma\' wieħed li diġà għandek fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dan l-oġġett diġà jinsab fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dan l-oġġett forsi diġà jinsab fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Diġà fil-kollezzjoni tiegħek';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Il-pjattaforma mhix appoġġjata';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Jekk jogħġbok attiva l-permess tal-ħażna fis-settings';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Permess tal-ħażna meħtieġ biex iżżid oġġetti';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Xi ħaġa marret ħażin. Jekk jogħġbok erġa\' pprova.';

  @override
  String get collectionActionEdit => 'Editja d-dettalji';

  @override
  String get collectionFabOpenActions => 'Iftaħ l-għażliet tal-żieda';

  @override
  String get collectionFilterAll => 'Kollox';

  @override
  String get collectionOfflineMode => 'Modalità offline';

  @override
  String get collectionSearchHint => 'Fittex';

  @override
  String get collectionSortTooltip => 'Issortja';

  @override
  String get commonDownloadFailedRetry =>
      'It-tniżżil falla. Ittaptap darbtejn biex terġa\' tipprova.';

  @override
  String get commonError => 'Żball';

  @override
  String get commonGotIt => 'Fhimt';

  @override
  String get commonLoading => 'Qed jillodja...';

  @override
  String get commonRetry => 'Erġa\' pprova';

  @override
  String get commonUnknown => 'Mhux magħruf';
}
