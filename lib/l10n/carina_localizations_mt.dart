// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Maltese (`mt`).
class CarinaLocalizationsMt extends CarinaLocalizations {
  CarinaLocalizationsMt([String locale = 'mt']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Xi ħaġa marret ħażin. Jekk jogħġbok erġa\' pprova.';

  @override
  String get collectionActionEdit => 'Editja d-dettalji';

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
