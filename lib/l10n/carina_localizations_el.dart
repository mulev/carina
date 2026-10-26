// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Modern Greek (`el`).
class CarinaLocalizationsEl extends CarinaLocalizations {
  CarinaLocalizationsEl([String locale = 'el']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Κάτι πήγε στραβά. Παρακαλώ δοκιμάστε ξανά.';

  @override
  String get collectionActionEdit => 'Επεξεργασία λεπτομερειών';

  @override
  String get collectionFabOpenActions => 'Άνοιγμα επιλογών προσθήκης';

  @override
  String get collectionFilterAll => 'Όλα';

  @override
  String get collectionOfflineMode => 'Εκτός σύνδεσης';

  @override
  String get collectionSearchHint => 'Αναζήτηση';

  @override
  String get collectionSortTooltip => 'Ταξινόμηση';

  @override
  String get commonDownloadFailedRetry =>
      'Η λήψη απέτυχε. Πατήστε δύο φορές για επανάληψη.';

  @override
  String get commonError => 'Σφάλμα';

  @override
  String get commonGotIt => 'Εντάξει';

  @override
  String get commonLoading => 'Φόρτωση...';

  @override
  String get commonRetry => 'Επανάληψη';

  @override
  String get commonUnknown => 'Άγνωστο';
}
