// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class CarinaLocalizationsBg extends CarinaLocalizations {
  CarinaLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нещо се обърка. Моля, опитайте отново.';

  @override
  String get collectionActionEdit => 'Редактиране на детайли';

  @override
  String get collectionFabOpenActions => 'Отвори опции за добавяне';

  @override
  String get collectionFilterAll => 'Всички';

  @override
  String get collectionOfflineMode => 'Офлайн режим';

  @override
  String get collectionSearchHint => 'Търси';

  @override
  String get collectionSortTooltip => 'Сортиране';

  @override
  String get commonDownloadFailedRetry =>
      'Изтеглянето е неуспешно. Докоснете двукратно за нов опит.';

  @override
  String get commonError => 'Грешка';

  @override
  String get commonGotIt => 'Ясно';

  @override
  String get commonLoading => 'Зареждане...';

  @override
  String get commonRetry => 'Опитай отново';

  @override
  String get commonUnknown => 'Неизвестно';
}
