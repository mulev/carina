// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Albanian (`sq`).
class CarinaLocalizationsSq extends CarinaLocalizations {
  CarinaLocalizationsSq([String locale = 'sq']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Shto gjithsesi';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Hap \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ky element përputhet me një që ekziston tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ky element është tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ky element mund të jetë tashmë në koleksionin tuaj.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Tashmë në koleksionin tuaj';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma nuk mbështetet';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ju lutemi aktivizoni lejen e ruajtjes në cilësimet';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Leja e ruajtjes kërkohet për të shtuar elemente';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Diçka shkoi keq. Ju lutem provoni përsëri.';

  @override
  String get catalogAddSourceAction => 'Shto';

  @override
  String get catalogAddSourceHint => 'Adresa';

  @override
  String get catalogAddSourceTitle => 'Shto katalogun';

  @override
  String get catalogAddSourceUnreachable => 'Kjo adresë nuk u përgjigj.';

  @override
  String get catalogAxisAuthor => 'Autori';

  @override
  String get catalogAxisLanguage => 'Gjuha';

  @override
  String get catalogAxisSubject => 'Tema';

  @override
  String get catalogBackToFrontPage => 'Kthehu te faqja kryesore';

  @override
  String get catalogCancelSearch => 'Anulo kërkimin';

  @override
  String get catalogClearSearch => 'Pastro kërkimin';

  @override
  String get catalogDropKind => 'Hiq llojin';

  @override
  String get catalogDropLanguage => 'Hiq gjuhën';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source ka $kind dhe ka elemente në $language. Por asgjë që është të dyja njëherësh.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Asnjë $kind në $language';
  }

  @override
  String get catalogErrorNetwork => 'Kontrolloni lidhjen dhe provoni përsëri.';

  @override
  String catalogFailBusy(String source) {
    return '$source është i zënë tani.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source nuk e ka më $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source nuk e hapi $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source kërkon një hyrje që ky aplikacion ende nuk mund ta japë.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host u përgjigj me diçka që ky aplikacion nuk mundi ta lexojë.';
  }

  @override
  String get catalogFrontPage => 'faqen kryesore';

  @override
  String get catalogGroupEverythingElse => 'Gjithçka tjetër';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elemente në këtë ekran. Grupimi: $axis',
      one: '$count element në këtë ekran. Grupimi: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Nuk ka asgjë te $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Më shumë nga ky katalog';

  @override
  String get catalogMoreInformation => 'Më shumë informacion';

  @override
  String get catalogNothingToAcquire =>
      'Nuk ka formate shkarkimi të disponueshme';

  @override
  String catalogNothingToShow(String source) {
    return '$source nuk publikoi asgjë për të shfaqur.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source e ka publikuar këtë vetëm në formatin $format, që ky aplikacion nuk mund ta hapë.';
  }

  @override
  String get catalogOtherFormats => 'Formate të tjera';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Ky aplikacion ngushton vetëm elementet e këtij ekrani. Pjesa tjetër e katalogut mbetet e njëjtë.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source i përgjigjet vetë kësaj, prandaj ngushtohet i gjithë katalogu.';
  }

  @override
  String get catalogPillAnyKind => 'Çdo gjë';

  @override
  String get catalogPillAnyLanguage => 'Çdo gjuhë';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Lloji · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Gjuha · $language';
  }

  @override
  String get catalogRemoveSource => 'Hiq';

  @override
  String catalogResultsFor(String query) {
    return 'Rezultate për “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · sot nuk përgjigjet';
  }

  @override
  String get catalogSearchHint => 'Kërko në këtë katalog';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Asgjë në $source nuk përputhet me “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Kërko';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source është tashmë në listën tuaj';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n nga $total në këtë ekran',
      one: '$n nga $total në këtë ekran',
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
      'wayIn': 'elemente në $language nga $source te $wayIn',
      'crumb': '$crumb · vetëm në $language, sipas katalogut',
      'search': '$source kërkoi “$query” te $kind e tij',
      'other': 'Një gjuhë, një lloj skedari: këtë e thotë vetë katalogu.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · renditja e vetë katalogut';
  }

  @override
  String get catalogSwitcherTitle => 'Katalogët';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Faqja kryesore e $source';
  }

  @override
  String get catalogTryAgain => 'Provo sërish';

  @override
  String catalogVisitWebsite(String source) {
    return 'Vizito $source';
  }

  @override
  String get collectionActionEdit => 'Ndrysho detajet';

  @override
  String get collectionFabOpenActions => 'Hap opsionet e shtimit';

  @override
  String get collectionFilterAll => 'Të gjitha';

  @override
  String get collectionOfflineMode => 'Jashtë linje';

  @override
  String get collectionSearchHint => 'Kërko';

  @override
  String get collectionSortTooltip => 'Rendit';

  @override
  String get commonCancel => 'Anulo';

  @override
  String get commonDownloadFailedRetry =>
      'Shkarkimi dështoi. Trokitni dy herë për të riprovuar.';

  @override
  String get commonError => 'Gabim';

  @override
  String get commonGotIt => 'E kuptova';

  @override
  String get commonLoading => 'Po ngarkohet...';

  @override
  String get commonRetry => 'Provo përsëri';

  @override
  String get commonUnknown => 'I panjohur';

  @override
  String get guidanceNextStep => 'Tjetër';

  @override
  String get guidancePreviousStep => 'Prapa';

  @override
  String get guidanceSkip => 'Kalo';

  @override
  String get helpFaq => 'Pyetjet e shpeshta';

  @override
  String get helpFaqNoResults => 'Nuk u gjetën pyetje përputhuese.';

  @override
  String get helpFaqSearchHint => 'Kërko pyetje...';

  @override
  String get helpTitle => 'Ndihmë';

  @override
  String get monetizationPaywallError =>
      'Diçka shkoi keq. Ju lutem provoni përsëri.';

  @override
  String get monetizationPaywallPurchaseButton => 'Zhblloko';

  @override
  String get monetizationPaywallRestoreButton => 'Rivendos blerjen';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Mirë se u ktheve. Gjithçka është e zhbllokuar sërish.';

  @override
  String get monetizationPaywallStoreRetry => 'Provo sërish';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Nuk mund të ngarkohen opsionet e blerjes. Ju lutemi provoni përsëri.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abonohu';

  @override
  String get monetizationPaywallSubtitle => 'Një blerje, e jotja përgjithmonë';

  @override
  String get monetizationPaywallTitle => 'Zhblloko gjithçka';

  @override
  String get monetizationRestoreNotFoundToast => 'Asnjë blerje nuk u gjet';

  @override
  String get monetizationRestorePurchasesAction => 'Rivendos blerjet';

  @override
  String get monetizationRestoreSuccessToast => 'Blerja u rivendos';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Falas';

  @override
  String get monetizationStatusLabel => 'Statusi';

  @override
  String get monetizationStatusUnlocked => 'Shkyçur';

  @override
  String get monetizationUnlockNudgeBody =>
      'Zhblloko gjithçka me një blerje të vetme.';

  @override
  String get monetizationUnlockNudgeCta => 'Zhblloko';

  @override
  String get monetizationUnlockNudgeDismiss => 'Jo tani';

  @override
  String get monetizationUnlockNudgeTitle => 'E keni shijuar?';

  @override
  String get viewerCloseTooltip => 'Mbyll';

  @override
  String get viewerContentsTooltip => 'Përmbajtja';

  @override
  String get viewerNextSectionTooltip => 'Seksioni tjetër';

  @override
  String get viewerNextUnitTooltip => 'Faqja tjetër';

  @override
  String get viewerPreviousSectionTooltip => 'Seksioni i mëparshëm';

  @override
  String get viewerPreviousUnitTooltip => 'Faqja e mëparshme';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Cilësimet';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Faqja $current nga $total';
  }
}
