// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class CarinaLocalizationsRu extends CarinaLocalizations {
  CarinaLocalizationsRu([String locale = 'ru']) : super(locale);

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
