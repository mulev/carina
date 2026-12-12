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
  String get catalogAddSourceAction => 'Додај';

  @override
  String get catalogAddSourceHint => 'Адреса';

  @override
  String get catalogAddSourceTitle => 'Додај каталог';

  @override
  String get catalogAddSourceUnreachable => 'Таа адреса не одговори.';

  @override
  String get catalogAxisAuthor => 'Автор';

  @override
  String get catalogAxisLanguage => 'Јазик';

  @override
  String get catalogAxisSubject => 'Тема';

  @override
  String get catalogBackToFrontPage => 'Назад на почетната страница';

  @override
  String get catalogCancelSearch => 'Откажи пребарување';

  @override
  String get catalogClearSearch => 'Избриши пребарување';

  @override
  String get catalogDropKind => 'Отстрани го видот';

  @override
  String get catalogDropLanguage => 'Отстрани го јазикот';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source има $kind и има ставки на $language. Но ништо што е и двете.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Нема $kind на $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Проверете ја врската и обидете се повторно.';

  @override
  String catalogFailBusy(String source) {
    return '$source е зафатен во моментов.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source повеќе нема $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source не отвори $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source бара најава што оваа апликација сè уште не може да ја даде.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host одговори со нешто што оваа апликација не можеше да го прочита.';
  }

  @override
  String get catalogFrontPage => 'почетната страница';

  @override
  String get catalogGroupEverythingElse => 'Сè останато';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ставки на овој екран, по $axis',
      one: '$count ставка на овој екран, по $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Во $crumb нема ништо.';
  }

  @override
  String get catalogMoreFromSource => 'Повеќе од овој каталог';

  @override
  String get catalogMoreInformation => 'Повеќе информации';

  @override
  String get catalogNothingToAcquire => 'Нема достапни формати за преземање';

  @override
  String catalogNothingToShow(String source) {
    return '$source не објави ништо за прикажување.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source го објави ова само во формат $format, кој оваа апликација не може да го отвори.';
  }

  @override
  String get catalogOtherFormats => 'Други формати';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Оваа апликација ги стеснува ставките само на овој екран. Остатокот од каталогот останува ист.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source одговара на ова сам, па се стеснува целиот каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Сè';

  @override
  String get catalogPillAnyLanguage => 'Сите јазици';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Вид · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Јазик · $language';
  }

  @override
  String get catalogRemoveSource => 'Отстрани';

  @override
  String catalogResultsFor(String query) {
    return 'Резултати за „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · денес не одговара';
  }

  @override
  String get catalogSearchHint => 'Пребарај во овој каталог';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Во $source нема ништо што одговара на „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Пребарај';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source веќе е на вашата листа';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n од $total на овој екран',
      one: '$n од $total на овој екран',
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
      'wayIn': 'ставки на $language од $source во $wayIn',
      'crumb': '$crumb · само на $language, според каталогот',
      'search': '$source пребара „$query“ во своите $kind',
      'other': 'Еден јазик, еден тип датотека: така вели самиот каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · редоследот на самиот каталог';
  }

  @override
  String get catalogSwitcherTitle => 'Каталози';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Почетна страница на $source';
  }

  @override
  String get catalogTryAgain => 'Обиди се повторно';

  @override
  String catalogVisitWebsite(String source) {
    return 'Посети $source';
  }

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
  String get commonCancel => 'Откажи';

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

  @override
  String get guidanceNextStep => 'Следно';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Прескокни';

  @override
  String get helpFaq => 'Чести прашања';

  @override
  String get helpFaqNoResults => 'Не се пронајдени соодветни прашања.';

  @override
  String get helpFaqSearchHint => 'Пребарај прашања...';

  @override
  String get helpTitle => 'Помош';

  @override
  String get monetizationPaywallError =>
      'Нешто тргна наопаку. Ве молиме обидете се повторно.';

  @override
  String get monetizationPaywallPurchaseButton => 'Отклучи';

  @override
  String get monetizationPaywallRestoreButton => 'Врати купувачка';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Добре дојдовте назад. Сè е повторно отклучено.';

  @override
  String get monetizationPaywallStoreRetry => 'Обиди се повторно';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Опциите за купување не може да се вчитаат. Обидете се повторно.';

  @override
  String get monetizationPaywallSubscribeButton => 'Претплати се';

  @override
  String get monetizationPaywallSubtitle => 'Една купувачка, ваша засекогаш';

  @override
  String get monetizationPaywallTitle => 'Отклучете сè';

  @override
  String get monetizationRestoreNotFoundToast => 'Не е пронајдено купување';

  @override
  String get monetizationRestorePurchasesAction => 'Врати купувања';

  @override
  String get monetizationRestoreSuccessToast => 'Купувањето е вратено';

  @override
  String get monetizationSectionTitle => 'Премиум';

  @override
  String get monetizationStatusFree => 'Бесплатно';

  @override
  String get monetizationStatusLabel => 'Статус';

  @override
  String get monetizationStatusUnlocked => 'Отклучено';

  @override
  String get monetizationUnlockNudgeBody =>
      'Отклучете сè со еднократна купувачка.';

  @override
  String get monetizationUnlockNudgeCta => 'Отклучи';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не сега';

  @override
  String get monetizationUnlockNudgeTitle => 'Уживавте?';

  @override
  String get viewerCloseTooltip => 'Затвори';

  @override
  String get viewerContentsTooltip => 'Содржина';

  @override
  String get viewerNextSectionTooltip => 'Следен дел';

  @override
  String get viewerNextUnitTooltip => 'Следна страница';

  @override
  String get viewerPreviousSectionTooltip => 'Претходен дел';

  @override
  String get viewerPreviousUnitTooltip => 'Претходна страница';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Поставки';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Страница $current од $total';
  }
}
