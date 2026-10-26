// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Ukrainian (`uk`).
class CarinaLocalizationsUk extends CarinaLocalizations {
  CarinaLocalizationsUk([String locale = 'uk']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Додати в будь-якому разі';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Відкрити \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Цей елемент збігається з елементом, який уже є у вашій колекції.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Цей елемент уже є у вашій колекції.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Цей елемент, можливо, вже є у вашій колекції.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Вже є у вашій колекції';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформа не підтримується';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Увімкніть доступ до сховища в налаштуваннях';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Для додавання елементів потрібен доступ до сховища';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Щось пішло не так. Будь ласка, спробуйте ще раз.';

  @override
  String get collectionActionEdit => 'Редагувати деталі';

  @override
  String get collectionFabOpenActions => 'Відкрити варіанти додавання';

  @override
  String get collectionFilterAll => 'Всі';

  @override
  String get collectionOfflineMode => 'Офлайн-режим';

  @override
  String get collectionSearchHint => 'Пошук';

  @override
  String get collectionSortTooltip => 'Сортування';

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
