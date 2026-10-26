// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Finnish (`fi`).
class CarinaLocalizationsFi extends CarinaLocalizations {
  CarinaLocalizationsFi([String locale = 'fi']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Jotain meni pieleen. Yritä uudelleen.';

  @override
  String get collectionActionEdit => 'Muokkaa tietoja';

  @override
  String get collectionFabOpenActions => 'Avaa lisäysasetukset';

  @override
  String get collectionFilterAll => 'Kaikki';

  @override
  String get collectionOfflineMode => 'Offline-tila';

  @override
  String get collectionSearchHint => 'Hae';

  @override
  String get collectionSortTooltip => 'Lajittele';

  @override
  String get commonDownloadFailedRetry =>
      'Lataus epäonnistui. Yritä uudelleen kaksoisnapauttamalla.';

  @override
  String get commonError => 'Virhe';

  @override
  String get commonGotIt => 'Selvä';

  @override
  String get commonLoading => 'Ladataan...';

  @override
  String get commonRetry => 'Yritä uudelleen';

  @override
  String get commonUnknown => 'Tuntematon';
}
