// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class CarinaLocalizationsHe extends CarinaLocalizations {
  CarinaLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage => 'משהו השתבש. אנא נסה שוב.';

  @override
  String get collectionActionEdit => 'ערוך פרטים';

  @override
  String get collectionFabOpenActions => 'פתח אפשרויות הוספה';

  @override
  String get collectionFilterAll => 'הכל';

  @override
  String get collectionOfflineMode => 'מצב לא מקוון';

  @override
  String get collectionSearchHint => 'חיפוש';

  @override
  String get collectionSortTooltip => 'מיון';

  @override
  String get commonDownloadFailedRetry =>
      'ההורדה נכשלה. הקישו הקשה כפולה כדי לנסות שוב.';

  @override
  String get commonError => 'שגיאה';

  @override
  String get commonGotIt => 'הבנתי';

  @override
  String get commonLoading => 'טוען...';

  @override
  String get commonRetry => 'נסה שוב';

  @override
  String get commonUnknown => 'לא ידוע';
}
