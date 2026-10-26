// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class CarinaLocalizationsUk extends CarinaLocalizations {
  CarinaLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Щось пішло не так. Будь ласка, спробуйте ще раз.';

  @override
  String get collectionActionEdit => 'Редагувати деталі';

  @override
  String get commonDownloadFailedRetry =>
      'Не вдалося завантажити. Двічі торкніться, щоб повторити.';

  @override
  String get commonError => 'Помилка';

  @override
  String get commonGotIt => 'Зрозуміло';

  @override
  String get commonLoading => 'Завантаження...';

  @override
  String get commonRetry => 'Повторити';

  @override
  String get commonUnknown => 'Невідомо';
}
