// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class CarinaLocalizationsBg extends CarinaLocalizations {
  CarinaLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Добави въпреки това';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Отвори \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Този елемент съвпада с вече съществуващ в колекцията ви.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Този елемент вече е в колекцията ви.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Този елемент може би вече е в колекцията ви.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Вече е в колекцията ви';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформата не се поддържа';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Моля, активирайте разрешението за съхранение в настройките';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Необходимо е разрешение за съхранение за добавяне на елементи';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нещо се обърка. Моля, опитайте отново.';

  @override
  String get catalogAddSourceAction => 'Добавяне';

  @override
  String get catalogAddSourceHint => 'Адрес';

  @override
  String get catalogAddSourceTitle => 'Добави каталог';

  @override
  String get catalogAddSourceUnreachable => 'Този адрес не отговори.';

  @override
  String get catalogAxisAuthor => 'Автор';

  @override
  String get catalogAxisLanguage => 'Език';

  @override
  String get catalogAxisSubject => 'Тема';

  @override
  String get catalogBackToFrontPage => 'Към началната страница';

  @override
  String get catalogCancelSearch => 'Отмени търсене';

  @override
  String get catalogClearSearch => 'Изчисти търсенето';

  @override
  String get catalogDropKind => 'Премахни вида';

  @override
  String get catalogDropLanguage => 'Премахни езика';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source има $kind, има и елементи на $language. Но няма нищо, което да е и двете.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Няма $kind на $language';
  }

  @override
  String get catalogErrorNetwork => 'Проверете връзката си и опитайте отново.';

  @override
  String catalogFailBusy(String source) {
    return '$source е зает в момента.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source вече няма $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source не отвори $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source иска вход, който това приложение още не може да направи.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host отговори с нещо, което това приложение не можа да прочете.';
  }

  @override
  String get catalogFrontPage => 'началната страница';

  @override
  String get catalogGroupEverythingElse => 'Всичко останало';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елементи на този екран, по $axis',
      one: '$count елемент на този екран, по $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'В $crumb няма нищо.';
  }

  @override
  String get catalogMoreFromSource => 'Още от този каталог';

  @override
  String get catalogMoreInformation => 'Повече информация';

  @override
  String get catalogNothingToAcquire => 'Няма налични формати за изтегляне';

  @override
  String catalogNothingToShow(String source) {
    return '$source не е публикувал нищо за показване.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source публикува това само във формат $format, който това приложение не може да отвори.';
  }

  @override
  String get catalogOtherFormats => 'Други формати';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Това приложение стеснява елементите само на този екран. Останалата част от каталога остава същата.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source отговаря на това сам, затова се стеснява целият каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Всичко';

  @override
  String get catalogPillAnyLanguage => 'Всички езици';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Вид · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Език · $language';
  }

  @override
  String get catalogRemoveSource => 'Премахване';

  @override
  String catalogResultsFor(String query) {
    return 'Резултати за „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · не отговаря днес';
  }

  @override
  String get catalogSearchHint => 'Търсене в този каталог';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'В $source няма нищо, което да съответства на „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Търси';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source вече е в списъка ви';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n от $total на този екран',
      one: '$n от $total на този екран',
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
      'wayIn': 'елементи на $language от $source в $wayIn',
      'crumb': '$crumb · само на $language, според каталога',
      'search': '$source потърси „$query“ сред своите $kind',
      'other': 'Един език, един тип файл: така казва самият каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · подредбата на самия каталог';
  }

  @override
  String get catalogSwitcherTitle => 'Каталози';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Начална страница на $source';
  }

  @override
  String get catalogTryAgain => 'Опитай отново';

  @override
  String catalogVisitWebsite(String source) {
    return 'Посетете $source';
  }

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
  String get commonCancel => 'Отмени';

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

  @override
  String get guidanceNextStep => 'Напред';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Пропусни';

  @override
  String get helpFaq => 'Чести въпроси';

  @override
  String get helpFaqNoResults => 'Не са намерени съвпадащи въпроси.';

  @override
  String get helpFaqSearchHint => 'Търсене на въпроси...';

  @override
  String get helpTitle => 'Помощ';

  @override
  String get monetizationPaywallError =>
      'Нещо се обърка. Моля, опитайте отново.';

  @override
  String get monetizationPaywallPurchaseButton => 'Отключи';

  @override
  String get monetizationPaywallRestoreButton => 'Възстанови покупката';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Добре дошли отново. Всичко е отключено пак.';

  @override
  String get monetizationPaywallStoreRetry => 'Опитай отново';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Неуспешно зареждане на опциите за покупка. Моля, опитайте отново.';

  @override
  String get monetizationPaywallSubscribeButton => 'Абонирай се';

  @override
  String get monetizationPaywallSubtitle => 'Еднократна покупка, завинаги ваша';

  @override
  String get monetizationPaywallTitle => 'Отключете всичко';

  @override
  String get monetizationRestoreNotFoundToast => 'Не е намерена покупка';

  @override
  String get monetizationRestorePurchasesAction => 'Възстанови покупки';

  @override
  String get monetizationRestoreSuccessToast => 'Покупката е възстановена';

  @override
  String get monetizationSectionTitle => 'Премиум';

  @override
  String get monetizationStatusFree => 'Безплатно';

  @override
  String get monetizationStatusLabel => 'Статус';

  @override
  String get monetizationStatusUnlocked => 'Отключено';

  @override
  String get monetizationUnlockNudgeBody =>
      'Отключете всичко с еднократна покупка.';

  @override
  String get monetizationUnlockNudgeCta => 'Отключи';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не сега';

  @override
  String get monetizationUnlockNudgeTitle => 'Хареса ли ти?';

  @override
  String get viewerCloseTooltip => 'Затвори';

  @override
  String get viewerContentsTooltip => 'Съдържание';

  @override
  String get viewerNextSectionTooltip => 'Следващ раздел';

  @override
  String get viewerNextUnitTooltip => 'Следваща страница';

  @override
  String get viewerPreviousSectionTooltip => 'Предишен раздел';

  @override
  String get viewerPreviousUnitTooltip => 'Предишна страница';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Настройки';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Страница $current от $total';
  }
}
