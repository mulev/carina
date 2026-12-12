// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Maltese (`mt`).
class CarinaLocalizationsMt extends CarinaLocalizations {
  CarinaLocalizationsMt([String locale = 'mt']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Żid xorta waħda';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Iftaħ \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Dan l-oġġett jaqbel ma\' wieħed li diġà għandek fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Dan l-oġġett diġà jinsab fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Dan l-oġġett forsi diġà jinsab fil-kollezzjoni tiegħek.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Diġà fil-kollezzjoni tiegħek';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Il-pjattaforma mhix appoġġjata';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Jekk jogħġbok attiva l-permess tal-ħażna fis-settings';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Permess tal-ħażna meħtieġ biex iżżid oġġetti';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Xi ħaġa marret ħażin. Jekk jogħġbok erġa\' pprova.';

  @override
  String get catalogAddSourceAction => 'Żid';

  @override
  String get catalogAddSourceHint => 'Indirizz';

  @override
  String get catalogAddSourceTitle => 'Żid katalgu';

  @override
  String get catalogAddSourceUnreachable => 'Dan l-indirizz ma weġibx.';

  @override
  String get catalogAxisAuthor => 'Awtur';

  @override
  String get catalogAxisLanguage => 'Lingwa';

  @override
  String get catalogAxisSubject => 'Suġġett';

  @override
  String get catalogBackToFrontPage => 'Lura għall-paġna ewlenija';

  @override
  String get catalogCancelSearch => 'Ikkanċella t-tfittxija';

  @override
  String get catalogClearSearch => 'Ħassar it-tfittxija';

  @override
  String get catalogDropKind => 'Neħħi t-tip';

  @override
  String get catalogDropLanguage => 'Neħħi l-ilsien';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source għandu $kind, u għandu oġġetti bl-ilsien $language. Imma xejn li hu t-tnejn.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'L-ebda $kind bl-ilsien $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Iċċekkja l-konnessjoni tiegħek u erġa\' pprova.';

  @override
  String catalogFailBusy(String source) {
    return '$source bħalissa huwa okkupat.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source m\'għadux joffri $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ma fetaħx $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source jitlob login li din l-app għadu ma jistax jagħti.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host wieġeb b\'xi ħaġa li din l-app ma setgħetx taqra.';
  }

  @override
  String get catalogFrontPage => 'il-paġna ewlenija';

  @override
  String get catalogGroupEverythingElse => 'Il-bqija';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count oġġett fuq dan l-iskrin. Raggruppament: $axis',
      many: '$count oġġett fuq dan l-iskrin. Raggruppament: $axis',
      few: '$count oġġetti fuq dan l-iskrin. Raggruppament: $axis',
      one: '$count oġġett fuq dan l-iskrin. Raggruppament: $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'M\'hemm xejn f\'$crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Aktar minn dan il-katalgu';

  @override
  String get catalogMoreInformation => 'Aktar informazzjoni';

  @override
  String get catalogNothingToAcquire => 'L-ebda format tan-niżżil disponibbli';

  @override
  String catalogNothingToShow(String source) {
    return '$source ma ppubblika xejn x\'juri.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source ippubblika dan biss fil-format $format, li din l-app ma tistax tiftaħ.';
  }

  @override
  String get catalogOtherFormats => 'Formati oħra';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Din l-app iddejjaq l-oġġetti f\'dan l-iskrin biss. Il-bqija tal-katalgu tibqa\' l-istess.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source iwieġeb dan hu stess, għalhekk jidjieq il-katalgu kollu.';
  }

  @override
  String get catalogPillAnyKind => 'Kollox';

  @override
  String get catalogPillAnyLanguage => 'Kwalunkwe lingwa';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tip · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Lingwa · $language';
  }

  @override
  String get catalogRemoveSource => 'Neħħi';

  @override
  String catalogResultsFor(String query) {
    return 'Riżultati għal “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · ma jweġibx illum';
  }

  @override
  String get catalogSearchHint => 'Fittex f\'dan il-katalgu';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'M\'hemm xejn f\'$source li jaqbel ma\' “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Fittex';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source diġà fil-lista tiegħek';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minn $total f\'din l-iskrin',
      many: '$n minn $total f\'din l-iskrin',
      few: '$n minn $total f\'din l-iskrin',
      two: '$n minn $total f\'din l-iskrin',
      one: '$n minn $total f\'din l-iskrin',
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
      'wayIn': 'oġġetti bil-$language minn $source f\'$wayIn',
      'crumb': '$crumb · bil-$language biss, skont il-katalgu',
      'search': '$source fittex “$query” fil-$kind tiegħu',
      'other':
          'Lingwa waħda, tip ta\' fajl wieħed: il-katalgu nnifsu jgħid hekk.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · l-ordni tal-katalgu nnifsu';
  }

  @override
  String get catalogSwitcherTitle => 'Katalgi';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Paġna ewlenija ta\' $source';
  }

  @override
  String get catalogTryAgain => 'Erġa\' pprova';

  @override
  String catalogVisitWebsite(String source) {
    return 'Żur $source';
  }

  @override
  String get collectionActionEdit => 'Editja d-dettalji';

  @override
  String get collectionFabOpenActions => 'Iftaħ l-għażliet tal-żieda';

  @override
  String get collectionFilterAll => 'Kollox';

  @override
  String get collectionOfflineMode => 'Modalità offline';

  @override
  String get collectionSearchHint => 'Fittex';

  @override
  String get collectionSortTooltip => 'Issortja';

  @override
  String get commonCancel => 'Ikkanċella';

  @override
  String get commonDownloadFailedRetry =>
      'It-tniżżil falla. Ittaptap darbtejn biex terġa\' tipprova.';

  @override
  String get commonError => 'Żball';

  @override
  String get commonGotIt => 'Fhimt';

  @override
  String get commonLoading => 'Qed jillodja...';

  @override
  String get commonRetry => 'Erġa\' pprova';

  @override
  String get commonUnknown => 'Mhux magħruf';

  @override
  String get guidanceNextStep => 'Li jmiss';

  @override
  String get guidancePreviousStep => 'Lura';

  @override
  String get guidanceSkip => 'Aqbeż';

  @override
  String get helpFaq => 'Mistoqsijiet frekwenti';

  @override
  String get helpFaqNoResults => 'Ma nstab l-ebda mistoqsija li taqbel.';

  @override
  String get helpFaqSearchHint => 'Fittex mistoqsijiet...';

  @override
  String get helpTitle => 'Għajnuna';

  @override
  String get monetizationPaywallError =>
      'Xi ħaġa marret ħażin. Jekk jogħġbok erġa\' pprova.';

  @override
  String get monetizationPaywallPurchaseButton => 'Iftaħ';

  @override
  String get monetizationPaywallRestoreButton => 'Irrestawra x-xirja';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Merħba lura. Kollox infetaħ mill-ġdid.';

  @override
  String get monetizationPaywallStoreRetry => 'Erġa\' pprova';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Ma setgħux jitgħabbew l-għażliet tax-xiri. Jekk jogħġbok erġa\' pprova.';

  @override
  String get monetizationPaywallSubscribeButton => 'Abbona';

  @override
  String get monetizationPaywallSubtitle => 'Xirja waħda, tiegħek għal dejjem';

  @override
  String get monetizationPaywallTitle => 'Iftaħ kollox';

  @override
  String get monetizationRestoreNotFoundToast => 'L-ebda xirja ma nstabet';

  @override
  String get monetizationRestorePurchasesAction => 'Irrestawra x-xirjiet';

  @override
  String get monetizationRestoreSuccessToast => 'Ix-xirja ġiet irrestawrata';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'B\'xejn';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Miftuħ';

  @override
  String get monetizationUnlockNudgeBody => 'Iftaħ kollox b\'xirja unika.';

  @override
  String get monetizationUnlockNudgeCta => 'Iftaħ';

  @override
  String get monetizationUnlockNudgeDismiss => 'Mhux issa';

  @override
  String get monetizationUnlockNudgeTitle => 'Gawdejtu?';

  @override
  String get viewerCloseTooltip => 'Agħlaq';

  @override
  String get viewerContentsTooltip => 'Werrej';

  @override
  String get viewerNextSectionTooltip => 'It-taqsima li jmiss';

  @override
  String get viewerNextUnitTooltip => 'Il-paġna li jmiss';

  @override
  String get viewerPreviousSectionTooltip => 'It-taqsima ta\' qabel';

  @override
  String get viewerPreviousUnitTooltip => 'Paġna ta\' qabel';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Impostazzjonijiet';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Paġna $current minn $total';
  }
}
