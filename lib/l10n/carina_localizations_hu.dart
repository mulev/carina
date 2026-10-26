// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class CarinaLocalizationsHu extends CarinaLocalizations {
  CarinaLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Valami hiba történt. Kérjük, próbáld újra.';

  @override
  String get collectionActionEdit => 'Részletek szerkesztése';

  @override
  String get commonDownloadFailedRetry =>
      'A letöltés nem sikerült. Koppintson duplán az újrapróbálkozáshoz.';

  @override
  String get commonError => 'Hiba';

  @override
  String get commonGotIt => 'Értem';

  @override
  String get commonLoading => 'Betöltés...';

  @override
  String get commonRetry => 'Újrapróbálás';

  @override
  String get commonUnknown => 'Ismeretlen';
}
