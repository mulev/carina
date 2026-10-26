// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Slovenian (`sl`).
class CarinaLocalizationsSl extends CarinaLocalizations {
  CarinaLocalizationsSl([String locale = 'sl']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Dodaj vseeno';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Odpri \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ta element ustreza enemu, ki je že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ta element je že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ta element je morda že v vaši zbirki.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Že v vaši zbirki';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma ni podprta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Omogočite dovoljenje za shrambo v nastavitvah';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Za dodajanje elementov je potrebno dovoljenje za shrambo';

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
