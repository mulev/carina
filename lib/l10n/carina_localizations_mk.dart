// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Macedonian (`mk`).
class CarinaLocalizationsMk extends CarinaLocalizations {
  CarinaLocalizationsMk([String locale = 'mk']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Сепак додај';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Отвори \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Оваа ставка се совпаѓа со ставка која веќе е во вашата збирка.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Оваа ставка веќе е во вашата збирка.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Оваа ставка можеби веќе е во вашата збирка.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Веќе е во вашата збирка';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформата не е поддржана';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Овозможете дозвола за складирање во поставките';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Потребна е дозвола за складирање за додавање ставки';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нешто тргна наопаку. Ве молиме обидете се повторно.';

  @override
  String get collectionActionEdit => 'Измени детали';

  @override
  String get collectionFabOpenActions => 'Отвори опции за додавање';

  @override
  String get collectionFilterAll => 'Сите';

  @override
  String get collectionOfflineMode => 'Офлајн режим';

  @override
  String get collectionSearchHint => 'Пребарај';

  @override
  String get collectionSortTooltip => 'Подреди';

  @override
  String get commonDownloadFailedRetry =>
      'Преземањето не успеа. Допрете двапати за да се обидете повторно.';

  @override
  String get commonError => 'Грешка';

  @override
  String get commonGotIt => 'Јасно';

  @override
  String get commonLoading => 'Вчитување...';

  @override
  String get commonRetry => 'Обиди се повторно';

  @override
  String get commonUnknown => 'Непознато';
}
