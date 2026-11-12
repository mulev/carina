// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Belarusian (`be`).
class CarinaLocalizationsBe extends CarinaLocalizations {
  CarinaLocalizationsBe([String locale = 'be']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Усё роўна дадаць';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Адкрыць \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Гэты элемент супадае з элементам з вашай калекцыі.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Гэты элемент ужо ёсць у вашай калекцыі.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Магчыма, гэты элемент ужо ёсць у вашай калекцыі.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Ужо ёсць у вашай калекцыі';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформа не падтрымліваецца';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Уключыце дазвол на захоўванне ў налады';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Дазвол на захоўванне патрабуецца для дадання элементаў';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нешта пайшло не так. Калі ласка, паўтарыце спробу.';

  @override
  String get catalogAddSourceAction => 'Дадаць';

  @override
  String get catalogAddSourceHint => 'Адрас';

  @override
  String get catalogAddSourceTitle => 'Дадаць каталог';

  @override
  String get catalogAddSourceUnreachable => 'Гэты адрас не адказаў.';

  @override
  String get catalogAxisAuthor => 'Аўтар';

  @override
  String get catalogAxisLanguage => 'Мова';

  @override
  String get catalogAxisSubject => 'Тэма';

  @override
  String get catalogBackToFrontPage => 'Да галоўнай старонкі';

  @override
  String get catalogCancelSearch => 'Адмяніць пошук';

  @override
  String get catalogClearSearch => 'Ачысціць пошук';

  @override
  String get catalogDropKind => 'Прыбраць тып';

  @override
  String get catalogDropLanguage => 'Прыбраць мову';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'У $source ёсць $kind, ёсць і элементы на мове $language. Але нічога, што адразу і тое, і другое.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Няма $kind на мове $language';
  }

  @override
  String get catalogErrorNetwork => 'Праверце падключэнне і паспрабуйце зноў.';

  @override
  String catalogFailBusy(String source) {
    return '$source зараз заняты.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source больш не прапануе $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source не адкрыў $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source патрабуе ўваход, які гэта праграма пакуль не можа даць.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host адказаў нечым, што гэта праграма не змог прачытаць.';
  }

  @override
  String get catalogFrontPage => 'галоўную старонку';

  @override
  String get catalogGroupEverythingElse => 'Усё астатняе';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count элементы на гэтым экране. Групоўка: $axis',
      many: '$count элементаў на гэтым экране. Групоўка: $axis',
      few: '$count элементы на гэтым экране. Групоўка: $axis',
      one: '$count элемент на гэтым экране. Групоўка: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'У $crumb нічога няма.';
  }

  @override
  String get catalogMoreFromSource => 'Яшчэ з гэтага каталога';

  @override
  String get catalogMoreInformation => 'Больш звестак';

  @override
  String get catalogNothingToAcquire => 'Няма даступных фарматаў для спампоўкі';

  @override
  String catalogNothingToShow(String source) {
    return '$source не апублікаваў нічога для паказу.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source апублікаваў гэта толькі ў фармаце $format, а такі фармат гэта праграма адкрыць не можа.';
  }

  @override
  String get catalogOtherFormats => 'Іншыя фарматы';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Гэта праграма звужае элементы толькі на гэтым экране. Астатні каталог не мяняецца.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source адказвае на гэта сам, таму звужаецца ўвесь каталог.';
  }

  @override
  String get catalogPillAnyKind => 'Усё';

  @override
  String get catalogPillAnyLanguage => 'Любая мова';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Тып · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Мова · $language';
  }

  @override
  String get catalogRemoveSource => 'Выдаліць';

  @override
  String catalogResultsFor(String query) {
    return 'Вынікі для «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · сёння не адказвае';
  }

  @override
  String get catalogSearchHint => 'Шукаць у гэтым каталогу';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'У $source нічога не адпавядае запыту «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Пошук';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source ужо ёсць у вашым спісе';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n з $total на гэтым экране',
      many: '$n з $total на гэтым экране',
      few: '$n з $total на гэтым экране',
      one: '$n з $total на гэтым экране',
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
      'wayIn': 'элементы на $language з $source у раздзеле $wayIn',
      'crumb': '$crumb · толькі на $language, паводле каталога',
      'search': '$source шукаў «$query» сярод сваіх $kind',
      'other': 'Адна мова, адзін тып файла: так кажа сам каталог.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · уласны парадак каталога';
  }

  @override
  String get catalogSwitcherTitle => 'Каталогі';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Галоўная старонка $source';
  }

  @override
  String get catalogTryAgain => 'Паўтарыць';

  @override
  String catalogVisitWebsite(String source) {
    return 'Наведаць $source';
  }

  @override
  String get collectionActionEdit => 'Змяніць дэталі';

  @override
  String get collectionFabOpenActions => 'Адкрыць параметры дадання';

  @override
  String get collectionFilterAll => 'Усе';

  @override
  String get collectionOfflineMode => 'Аўтаномны рэжым';

  @override
  String get collectionSearchHint => 'Пошук';

  @override
  String get collectionSortTooltip => 'Сартаванне';

  @override
  String get commonCancel => 'Адмяніць';

  @override
  String get commonDownloadFailedRetry =>
      'Не ўдалося спампаваць. Націсніце двойчы, каб паўтарыць.';

  @override
  String get commonError => 'Памылка';

  @override
  String get commonGotIt => 'Зразумела';

  @override
  String get commonLoading => 'Загрузка...';

  @override
  String get commonRetry => 'Паспрабаваць зноў';

  @override
  String get commonUnknown => 'Невядома';

  @override
  String get guidanceNextStep => 'Далей';

  @override
  String get guidancePreviousStep => 'Назад';

  @override
  String get guidanceSkip => 'Прапусціць';

  @override
  String get helpFaq => 'Частыя пытанні';

  @override
  String get helpFaqNoResults => 'Адпаведных пытанняў не знойдзена.';

  @override
  String get helpFaqSearchHint => 'Пошук пытанняў...';

  @override
  String get helpTitle => 'Даведка';

  @override
  String get monetizationPaywallError =>
      'Нешта пайшло не так. Калі ласка, паўтарыце спробу.';

  @override
  String get monetizationPaywallPurchaseButton => 'Адкрыць';

  @override
  String get monetizationPaywallRestoreButton => 'Аднавіць куплю';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'З вяртаннем. Усё зноў адкрыта.';

  @override
  String get monetizationPaywallStoreRetry => 'Паўтарыць';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Не ўдалося загрузіць варыянты пакупкі. Калі ласка, паспрабуйце яшчэ раз.';

  @override
  String get monetizationPaywallSubscribeButton => 'Падпісацца';

  @override
  String get monetizationPaywallSubtitle => 'Адна аплата — назаўсёды';

  @override
  String get monetizationPaywallTitle => 'Адкрыйце ўсё';

  @override
  String get monetizationRestoreNotFoundToast => 'Пакупак не знойдзена';

  @override
  String get monetizationRestorePurchasesAction => 'Аднавіць пакупкі';

  @override
  String get monetizationRestoreSuccessToast => 'Пакупка адноўлена';

  @override
  String get monetizationSectionTitle => 'Прэміум';

  @override
  String get monetizationStatusFree => 'Бясплатна';

  @override
  String get monetizationStatusLabel => 'Стан';

  @override
  String get monetizationStatusUnlocked => 'Разблакіравана';

  @override
  String get monetizationUnlockNudgeBody => 'Адкрыйце ўсё за адну аплату.';

  @override
  String get monetizationUnlockNudgeCta => 'Адкрыць';

  @override
  String get monetizationUnlockNudgeDismiss => 'Не зараз';

  @override
  String get monetizationUnlockNudgeTitle => 'Спадабалася?';

  @override
  String get viewerCloseTooltip => 'Закрыць';

  @override
  String get viewerContentsTooltip => 'Змест';

  @override
  String get viewerNextSectionTooltip => 'Наступны раздзел';

  @override
  String get viewerNextUnitTooltip => 'Наступная старонка';

  @override
  String get viewerPreviousSectionTooltip => 'Папярэдні раздзел';

  @override
  String get viewerPreviousUnitTooltip => 'Папярэдняя старонка';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get viewerSettingsTooltip => 'Налады';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Старонка $current з $total';
  }
}
