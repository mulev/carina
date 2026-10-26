// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class CarinaLocalizationsRu extends CarinaLocalizations {
  CarinaLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Добавить в любом случае';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Открыть \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Этот элемент совпадает с элементом, который уже есть в вашей коллекции.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Этот элемент уже есть в вашей коллекции.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Этот элемент, возможно, уже есть в вашей коллекции.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Уже есть в вашей коллекции';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформа не поддерживается';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Включите доступ к хранилищу в настройках';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Для добавления элементов требуется доступ к хранилищу';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Что-то пошло не так. Повторите попытку.';

  @override
  String get collectionActionEdit => 'Редактировать детали';

  @override
  String get collectionFabOpenActions => 'Открыть параметры добавления';

  @override
  String get collectionFilterAll => 'Все';

  @override
  String get collectionOfflineMode => 'Офлайн-режим';

  @override
  String get collectionSearchHint => 'Поиск';

  @override
  String get collectionSortTooltip => 'Сортировка';

  @override
  String get commonDownloadFailedRetry =>
      'Не удалось загрузить. Коснитесь дважды, чтобы повторить.';

  @override
  String get commonError => 'Ошибка';

  @override
  String get commonGotIt => 'Понятно';

  @override
  String get commonLoading => 'Загрузка...';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonUnknown => 'Неизвестно';
}
