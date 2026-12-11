// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class CarinaLocalizationsSr extends CarinaLocalizations {
  CarinaLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Додај свеједно';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Отвори \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ова ставка одговара ставци која је већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ова ставка је већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ова ставка је можда већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Већ је у вашој збирци';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформа није подржана';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Омогућите дозволу за складиштење у подешавањима';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Дозвола за складиштење је потребна за додавање ставки';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нешто је пошло наопако. Молимо покушајте поново.';

  @override
  String get catalogAddSourceAction => 'Додај';

  @override
  String get catalogAddSourceHint => 'Адреса';

  @override
  String get catalogAddSourceTitle => 'Додај каталог';

  @override
  String get catalogAddSourceUnreachable => 'Та адреса није одговорила.';

  @override
  String get catalogAxisAuthor => 'Аутор';

  @override
  String get catalogAxisLanguage => 'Језик';

  @override
  String get catalogAxisSubject => 'Тема';

  @override
  String get catalogBackToFrontPage => 'Назад на почетну страницу';

  @override
  String get catalogCancelSearch => 'Откажи претрагу';

  @override
  String get catalogClearSearch => 'Очисти претрагу';

  @override
  String get catalogDropKind => 'Уклони врсту';

  @override
  String get catalogDropLanguage => 'Уклони језик';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source има $kind и има ставке на језику $language. Али ништа што је обоје.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Нема $kind на језику $language';
  }

  @override
  String get catalogErrorNetwork => 'Проверите везу и покушајте поново.';

  @override
  String catalogFailBusy(String source) {
    return '$source је тренутно заузет.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source више не нуди $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source није отворио $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source тражи пријаву коју ова апликација још не може да да.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host је одговорио нечим што ова апликација није могла да прочита.';
  }

  @override
  String get catalogFrontPage => 'почетну страницу';

  @override
  String get catalogGroupEverythingElse => 'Све остало';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ставки на овом екрану. Груписање: $axis',
      few: '$count ставке на овом екрану. Груписање: $axis',
      one: '$count ставка на овом екрану. Груписање: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'У $crumb нема ничега.';
  }

  @override
  String get catalogMoreFromSource => 'Још из овог каталога';

  @override
  String get catalogMoreInformation => 'Више информација';

  @override
  String get catalogNothingToAcquire => 'Нема доступних формата за преузимање';

  @override
  String catalogNothingToShow(String source) {
    return '$source није објавио ништа за приказ.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source је ово објавио само у формату $format, који ова апликација не може да отвори.';
  }

  @override
  String get catalogOtherFormats => 'Други формати';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ова апликација сужава ставке само на овом екрану. Остатак каталога остаје исти.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source на ово одговара сам, па се сужава цео каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Све';

  @override
  String get catalogPillAnyLanguage => 'Сви језици';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Врста · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Језик · $language';
  }

  @override
  String get catalogRemoveSource => 'Уклони';

  @override
  String catalogResultsFor(String query) {
    return 'Резултати за „$query“';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · данас не одговара';
  }

  @override
  String get catalogSearchHint => 'Претражи овај каталог';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'У каталогу $source ништа не одговара упиту „$query“.';
  }

  @override
  String get catalogSearchTooltip => 'Претражи';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source је већ на вашој листи';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n од $total на овом екрану',
      few: '$n од $total на овом екрану',
      one: '$n од $total на овом екрану',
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
      'wayIn': 'ставке на $language из $source у $wayIn',
      'crumb': '$crumb · само на $language, према каталогу',
      'search': '$source је претражио своје $kind за „$query“',
      'other': 'Један језик, једна врста датотеке: тако каже сам каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · редослед самог каталога';
  }

  @override
  String get catalogSwitcherTitle => 'Каталози';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source – почетна страница';
  }

  @override
  String get catalogTryAgain => 'Покушај поново';

  @override
  String catalogVisitWebsite(String source) {
    return 'Посети $source';
  }

  @override
  String get collectionActionEdit => 'Уреди детаље';

  @override
  String get collectionFabOpenActions => 'Отвори опције додавања';

  @override
  String get collectionFilterAll => 'Све';

  @override
  String get collectionOfflineMode => 'Ванмрежни режим';

  @override
  String get collectionSearchHint => 'Претражи';

  @override
  String get collectionSortTooltip => 'Сортирај';

  @override
  String get commonCancel => 'Откажи';

  @override
  String get commonDownloadFailedRetry =>
      'Преузимање није успело. Двапут додирните да покушате поново.';

  @override
  String get commonError => 'Грешка';

  @override
  String get commonGotIt => 'Разумем';

  @override
  String get commonLoading => 'Учитавање...';

  @override
  String get commonRetry => 'Покушај поново';

  @override
  String get commonUnknown => 'Непознато';

  @override
  String get guidanceNextStep => 'Даље';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Прескочи';

  @override
  String get helpFaq => 'Честа питања';

  @override
  String get helpFaqNoResults => 'Нису пронађена одговарајућа питања.';

  @override
  String get helpFaqSearchHint => 'Претражи питања...';

  @override
  String get helpTitle => 'Помоћ';

  @override
  String get monetizationPaywallError =>
      'Нешто је пошло наопако. Молимо покушајте поново.';

  @override
  String get monetizationPaywallPurchaseButton => 'Откључај';

  @override
  String get monetizationPaywallRestoreButton => 'Врати куповину';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Добро дошли назад. Све је поново откључано.';

  @override
  String get monetizationPaywallStoreRetry => 'Покушај поново';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Opcije kupovine se ne mogu učitati. Molimo pokušajte ponovo.';

  @override
  String get monetizationPaywallSubscribeButton => 'Претплати се';

  @override
  String get monetizationPaywallSubtitle => 'Једна куповина, заувек ваша';

  @override
  String get monetizationPaywallTitle => 'Откључајте све';

  @override
  String get monetizationRestoreNotFoundToast => 'Куповина није пронађена';

  @override
  String get monetizationRestorePurchasesAction => 'Обнови куповине';

  @override
  String get monetizationRestoreSuccessToast => 'Куповина обновљена';

  @override
  String get monetizationSectionTitle => 'Премиум';

  @override
  String get monetizationStatusFree => 'Бесплатно';

  @override
  String get monetizationStatusLabel => 'Статус';

  @override
  String get monetizationStatusUnlocked => 'Откључано';

  @override
  String get monetizationUnlockNudgeBody =>
      'Откључајте све једнократном куповином.';

  @override
  String get monetizationUnlockNudgeCta => 'Откључај';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не сада';

  @override
  String get monetizationUnlockNudgeTitle => 'Свидело вам се?';

  @override
  String get viewerCloseTooltip => 'Затвори';

  @override
  String get viewerContentsTooltip => 'Садржај';

  @override
  String get viewerNextSectionTooltip => 'Следећи одељак';

  @override
  String get viewerNextUnitTooltip => 'Следећа страна';

  @override
  String get viewerPreviousSectionTooltip => 'Претходни одељак';

  @override
  String get viewerPreviousUnitTooltip => 'Претходна страна';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Подешавања';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Страница $current од $total';
  }
}
