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
  String get catalogAddSourceAction => 'Добавить';

  @override
  String get catalogAddSourceHint => 'Адрес';

  @override
  String get catalogAddSourceTitle => 'Добавить каталог';

  @override
  String get catalogAddSourceUnreachable => 'Этот адрес не ответил.';

  @override
  String get catalogAxisAuthor => 'Автор';

  @override
  String get catalogAxisLanguage => 'Язык';

  @override
  String get catalogAxisSubject => 'Тема';

  @override
  String get catalogBackToFrontPage => 'На главную страницу';

  @override
  String get catalogCancelSearch => 'Отменить поиск';

  @override
  String get catalogClearSearch => 'Очистить поиск';

  @override
  String get catalogDropKind => 'Убрать тип';

  @override
  String get catalogDropLanguage => 'Убрать язык';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'В $source есть $kind и есть элементы на языке $language. Но нет ничего, что было бы и тем и другим.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Нет $kind на языке $language';
  }

  @override
  String get catalogErrorNetwork => 'Проверьте подключение и попробуйте снова.';

  @override
  String catalogFailBusy(String source) {
    return '$source сейчас занят.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source больше не предлагает $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source не открыл $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source просит вход, который это приложение пока не умеет.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host ответил чем-то, что это приложение не смогло прочитать.';
  }

  @override
  String get catalogFrontPage => 'главную страницу';

  @override
  String get catalogGroupEverythingElse => 'Всё остальное';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элемента на этом экране. Группировка: $axis',
      many: '$count элементов на этом экране. Группировка: $axis',
      few: '$count элемента на этом экране. Группировка: $axis',
      one: '$count элемент на этом экране. Группировка: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'В $crumb ничего нет.';
  }

  @override
  String get catalogMoreFromSource => 'Ещё из этого каталога';

  @override
  String get catalogMoreInformation => 'Подробнее';

  @override
  String get catalogNothingToAcquire => 'Нет доступных форматов для загрузки';

  @override
  String catalogNothingToShow(String source) {
    return '$source не опубликовал ничего для показа.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source опубликовал это только в формате $format, который это приложение открыть не может.';
  }

  @override
  String get catalogOtherFormats => 'Другие форматы';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Это приложение сужает элементы только на этом экране. Остальной каталог не меняется.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source отвечает на это сам, поэтому сужается весь каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Всё';

  @override
  String get catalogPillAnyLanguage => 'Любой язык';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Тип · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Язык · $language';
  }

  @override
  String get catalogRemoveSource => 'Удалить';

  @override
  String catalogResultsFor(String query) {
    return 'Результаты для «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · сегодня не отвечает';
  }

  @override
  String get catalogSearchHint => 'Искать в этом каталоге';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'В каталоге $source ничего не найдено по запросу «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Поиск';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source уже есть в вашем списке';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n из $total на этом экране',
      many: '$n из $total на этом экране',
      few: '$n из $total на этом экране',
      one: '$n из $total на этом экране',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb · $count';
  }

  @override
  String catalogStatusSourceNarrowed(
    String listKind,
    String source,
    String language,
    String wayIn,
    String crumb,
    String kind,
    String query,
  ) {
    String _temp0 = intl.Intl.selectLogic(listKind, {
      'wayIn': 'элементы на $language из $source в разделе $wayIn',
      'crumb': '$crumb · только на $language, по данным каталога',
      'search': '$source искал «$query» среди своих $kind',
      'other': 'Один язык, один тип файла: так говорит сам каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · порядок самого каталога';
  }

  @override
  String get catalogSwitcherTitle => 'Каталоги';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Главная страница $source';
  }

  @override
  String get catalogTryAgain => 'Повторить';

  @override
  String catalogVisitWebsite(String source) {
    return 'Открыть $source';
  }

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
  String get commonCancel => 'Отмена';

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

  @override
  String get guidanceNextStep => 'Далее';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Пропустить';

  @override
  String get helpFaq => 'Частые вопросы';

  @override
  String get helpFaqNoResults => 'Подходящих вопросов не найдено.';

  @override
  String get helpFaqSearchHint => 'Поиск вопросов...';

  @override
  String get helpTitle => 'Справка';

  @override
  String get monetizationPaywallError =>
      'Что-то пошло не так. Повторите попытку.';

  @override
  String get monetizationPaywallPurchaseButton => 'Открыть';

  @override
  String get monetizationPaywallRestoreButton => 'Восстановить покупку';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'С возвращением. Всё снова открыто.';

  @override
  String get monetizationPaywallStoreRetry => 'Повторить';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Не удалось загрузить варианты покупки. Пожалуйста, попробуйте снова.';

  @override
  String get monetizationPaywallSubscribeButton => 'Оформить подписку';

  @override
  String get monetizationPaywallSubtitle => 'Одна покупка — навсегда ваша';

  @override
  String get monetizationPaywallTitle => 'Откройте всё';

  @override
  String get monetizationRestoreNotFoundToast => 'Покупок не найдено';

  @override
  String get monetizationRestorePurchasesAction => 'Восстановить покупки';

  @override
  String get monetizationRestoreSuccessToast => 'Покупка восстановлена';

  @override
  String get monetizationSectionTitle => 'Премиум';

  @override
  String get monetizationStatusFree => 'Бесплатно';

  @override
  String get monetizationStatusLabel => 'Статус';

  @override
  String get monetizationStatusUnlocked => 'Разблокировано';

  @override
  String get monetizationUnlockNudgeBody => 'Откройте всё за одну покупку.';

  @override
  String get monetizationUnlockNudgeCta => 'Открыть';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не сейчас';

  @override
  String get monetizationUnlockNudgeTitle => 'Понравилось?';

  @override
  String get viewerCloseTooltip => 'Закрыть';

  @override
  String get viewerContentsTooltip => 'Содержание';

  @override
  String get viewerNextSectionTooltip => 'Следующий раздел';

  @override
  String get viewerNextUnitTooltip => 'Следующая страница';

  @override
  String get viewerPreviousSectionTooltip => 'Предыдущий раздел';

  @override
  String get viewerPreviousUnitTooltip => 'Предыдущая страница';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Настройки';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Страница $current из $total';
  }
}
