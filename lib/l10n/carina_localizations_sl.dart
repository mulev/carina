// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovenian (`sl`).
class CarinaLocalizationsSl extends CarinaLocalizations {
  CarinaLocalizationsSl([String locale = 'sl']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Nekaj je šlo narobe. Prosimo poskusite znova.';

  @override
  String get collectionActionEdit => 'Uredi podrobnosti';

  @override
  String get collectionFabOpenActions => 'Odpri možnosti dodajanja';

  @override
  String get collectionFilterAll => 'Vse';

  @override
  String get collectionOfflineMode => 'Brez povezave';

  @override
  String get collectionSearchHint => 'Iskanje';

  @override
  String get collectionSortTooltip => 'Razvrsti';

  @override
  String get commonDownloadFailedRetry =>
      'Prenos ni uspel. Dvakrat tapnite za vnovičen poskus.';

  @override
  String get commonError => 'Napaka';

  @override
  String get commonGotIt => 'Razumem';

  @override
  String get commonLoading => 'Nalaganje...';

  @override
  String get commonRetry => 'Poskusi znova';

  @override
  String get commonUnknown => 'Neznano';
}
