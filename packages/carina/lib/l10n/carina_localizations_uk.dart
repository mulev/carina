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
  String get catalogAddSourceAction => 'Додати';

  @override
  String get catalogAddSourceHint => 'Адреса';

  @override
  String get catalogAddSourceTitle => 'Додати каталог';

  @override
  String get catalogAddSourceUnreachable => 'Ця адреса не відповіла.';

  @override
  String get catalogAxisAuthor => 'Автор';

  @override
  String get catalogAxisLanguage => 'Мова';

  @override
  String get catalogAxisSubject => 'Тема';

  @override
  String get catalogBackToFrontPage => 'На головну сторінку';

  @override
  String get catalogCancelSearch => 'Скасувати пошук';

  @override
  String get catalogClearSearch => 'Очистити пошук';

  @override
  String get catalogDropKind => 'Прибрати тип';

  @override
  String get catalogDropLanguage => 'Прибрати мову';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'У $source є $kind і є елементи мовою $language. Але немає нічого, що було б і тим, і тим.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Немає $kind мовою $language';
  }

  @override
  String get catalogErrorNetwork => 'Перевірте з\'єднання та спробуйте ще раз.';

  @override
  String catalogFailBusy(String source) {
    return '$source зараз зайнятий.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source більше не пропонує $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source не відкрив $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source просить вхід, який цей застосунок поки не може надати.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host відповів чимось, що цей застосунок не зміг прочитати.';
  }

  @override
  String get catalogFrontPage => 'головну сторінку';

  @override
  String get catalogGroupEverythingElse => 'Усе інше';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count елементи на цьому екрані. Групування: $axis',
      many: '$count елементів на цьому екрані. Групування: $axis',
      few: '$count елементи на цьому екрані. Групування: $axis',
      one: '$count елемент на цьому екрані. Групування: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'У $crumb нічого немає.';
  }

  @override
  String get catalogMoreFromSource => 'Ще з цього каталогу';

  @override
  String get catalogMoreInformation => 'Докладніше';

  @override
  String get catalogNothingToAcquire =>
      'Немає доступних форматів для завантаження';

  @override
  String catalogNothingToShow(String source) {
    return '$source не опублікував нічого для показу.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source опублікував це лише у форматі $format, який цей застосунок не може відкрити.';
  }

  @override
  String get catalogOtherFormats => 'Інші формати';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Цей застосунок звужує елементи лише на цьому екрані. Решта каталогу не змінюється.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source відповідає на це сам, тому звужується весь каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Усе';

  @override
  String get catalogPillAnyLanguage => 'Будь-яка мова';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Тип · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Мова · $language';
  }

  @override
  String get catalogRemoveSource => 'Вилучити';

  @override
  String catalogResultsFor(String query) {
    return 'Результати для «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · сьогодні не відповідає';
  }

  @override
  String get catalogSearchHint => 'Шукати в цьому каталозі';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'У каталозі $source немає нічого за запитом «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Пошук';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source вже є у вашому списку';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n з $total на цьому екрані',
      many: '$n з $total на цьому екрані',
      few: '$n з $total на цьому екрані',
      one: '$n з $total на цьому екрані',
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
      'wayIn': 'елементи мовою $language з $source у розділі $wayIn',
      'crumb': '$crumb · лише мовою $language, за даними каталогу',
      'search': '$source шукав «$query» серед своїх $kind',
      'other': 'Одна мова, один тип файлу: так каже сам каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · порядок самого каталогу';
  }

  @override
  String get catalogSwitcherTitle => 'Каталоги';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Головна сторінка $source';
  }

  @override
  String get catalogTryAgain => 'Повторити';

  @override
  String catalogVisitWebsite(String source) {
    return 'Відкрити $source';
  }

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
  String get commonCancel => 'Скасувати';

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

  @override
  String get guidanceNextStep => 'Далі';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Пропустити';

  @override
  String get helpFaq => 'Часті запитання';

  @override
  String get helpFaqNoResults => 'Відповідних запитань не знайдено.';

  @override
  String get helpFaqSearchHint => 'Пошук запитань...';

  @override
  String get helpTitle => 'Довідка';

  @override
  String get monetizationPaywallError =>
      'Щось пішло не так. Будь ласка, спробуйте ще раз.';

  @override
  String get monetizationPaywallPurchaseButton => 'Відкрити';

  @override
  String get monetizationPaywallRestoreButton => 'Відновити покупку';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'З поверненням. Усе знову відкрито.';

  @override
  String get monetizationPaywallStoreRetry => 'Повторити';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Не вдалося завантажити варіанти покупки. Будь ласка, спробуйте знову.';

  @override
  String get monetizationPaywallSubscribeButton => 'Оформити підписку';

  @override
  String get monetizationPaywallSubtitle => 'Одна покупка — назавжди ваша';

  @override
  String get monetizationPaywallTitle => 'Відкрийте все';

  @override
  String get monetizationRestoreNotFoundToast => 'Покупок не знайдено';

  @override
  String get monetizationRestorePurchasesAction => 'Відновити покупки';

  @override
  String get monetizationRestoreSuccessToast => 'Покупку відновлено';

  @override
  String get monetizationSectionTitle => 'Преміум';

  @override
  String get monetizationStatusFree => 'Безкоштовно';

  @override
  String get monetizationStatusLabel => 'Статус';

  @override
  String get monetizationStatusUnlocked => 'Розблоковано';

  @override
  String get monetizationUnlockNudgeBody => 'Відкрийте все за одну покупку.';

  @override
  String get monetizationUnlockNudgeCta => 'Відкрити';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не зараз';

  @override
  String get monetizationUnlockNudgeTitle => 'Сподобалось?';

  @override
  String get viewerCloseTooltip => 'Закрити';

  @override
  String get viewerContentsTooltip => 'Зміст';

  @override
  String get viewerNextSectionTooltip => 'Наступний розділ';

  @override
  String get viewerNextUnitTooltip => 'Наступна сторінка';

  @override
  String get viewerPreviousSectionTooltip => 'Попередній розділ';

  @override
  String get viewerPreviousUnitTooltip => 'Попередня сторінка';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Налаштування';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Сторінка $current з $total';
  }
}
