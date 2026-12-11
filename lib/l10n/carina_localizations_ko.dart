// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class CarinaLocalizationsKo extends CarinaLocalizations {
  CarinaLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => '그래도 추가';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" 열기';
  }

  @override
  String get acquisitionDuplicateSheetBody => '이 항목은 컬렉션에 이미 있는 항목과 일치합니다.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      '이 항목은 이미 컬렉션에 있습니다.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      '이 항목은 이미 컬렉션에 있을 수 있습니다.';

  @override
  String get acquisitionDuplicateSheetTitle => '이미 컬렉션에 있습니다';

  @override
  String get acquisitionPermissionPlatformNotSupported => '지원되지 않는 플랫폼입니다';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      '설정에서 저장소 권한을 활성화해 주세요';

  @override
  String get acquisitionPermissionStorageRequired => '항목을 추가하려면 저장소 권한이 필요합니다';

  @override
  String get bootstrapErrorSurfaceMessage => '문제가 발생했습니다. 다시 시도해 주세요.';

  @override
  String get catalogAddSourceAction => '추가';

  @override
  String get catalogAddSourceHint => '주소';

  @override
  String get catalogAddSourceTitle => '카탈로그 추가';

  @override
  String get catalogAddSourceUnreachable => '해당 주소가 응답하지 않았습니다.';

  @override
  String get catalogAxisAuthor => '저자';

  @override
  String get catalogAxisLanguage => '언어';

  @override
  String get catalogAxisSubject => '주제';

  @override
  String get catalogBackToFrontPage => '첫 화면으로';

  @override
  String get catalogCancelSearch => '검색 취소';

  @override
  String get catalogClearSearch => '검색 지우기';

  @override
  String get catalogDropKind => '종류 지우기';

  @override
  String get catalogDropLanguage => '언어 지우기';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source에는 $kind도 있고 $language 항목도 있습니다. 하지만 둘 다인 것은 없습니다.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '$language $kind 없음';
  }

  @override
  String get catalogErrorNetwork => '연결을 확인하고 다시 시도하세요.';

  @override
  String catalogFailBusy(String source) {
    return '$source이(가) 지금 바쁩니다.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source에 $what이(가) 더 이상 없습니다.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source이(가) $what을(를) 열지 못했습니다.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source이(가) 로그인을 요구하지만 이 앱은 아직 제공할 수 없습니다.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host이(가) 이 앱이 읽을 수 없는 응답을 보냈습니다.';
  }

  @override
  String get catalogFrontPage => '첫 화면';

  @override
  String get catalogGroupEverythingElse => '그 밖의 책';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이 화면의 항목 $count개, $axis별',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb에 아무것도 없습니다.';
  }

  @override
  String get catalogMoreFromSource => '이 카탈로그의 다른 항목';

  @override
  String get catalogMoreInformation => '추가 정보';

  @override
  String get catalogNothingToAcquire => '사용 가능한 다운로드 형식이 없습니다';

  @override
  String catalogNothingToShow(String source) {
    return '$source이(가) 표시할 항목을 공개하지 않았습니다.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source은(는) 이 항목을 $format 형식으로만 공개했고, 이 앱은 그 형식을 열 수 없습니다.';
  }

  @override
  String get catalogOtherFormats => '다른 형식';

  @override
  String get catalogPickerHeaderAppAnswers =>
      '이 앱은 이 화면의 항목만 좁힙니다. 카탈로그의 나머지는 그대로입니다.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source에서 직접 처리하므로 카탈로그 전체가 좁혀집니다.';
  }

  @override
  String get catalogPillAnyKind => '전체';

  @override
  String get catalogPillAnyLanguage => '모든 언어';

  @override
  String catalogPillKindAnswer(String kind) {
    return '종류 · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return '언어 · $language';
  }

  @override
  String get catalogRemoveSource => '제거';

  @override
  String catalogResultsFor(String query) {
    return '“$query” 검색 결과';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · 오늘 응답하지 않음';
  }

  @override
  String get catalogSearchHint => '이 카탈로그 검색';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source에 “$query”과(와) 일치하는 항목이 없습니다.';
  }

  @override
  String get catalogSearchTooltip => '검색';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source이(가) 이미 목록에 있습니다';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '이 화면에 $total개 중 $n개',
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
      'wayIn': '$source의 $language 항목, $wayIn',
      'crumb': '$crumb · 카탈로그 기준 $language만',
      'search': '$source이(가) $kind에서 “$query”을(를) 검색했습니다',
      'other': '언어 하나, 파일 형식 하나 — 카탈로그가 그렇게 밝힙니다.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · 카탈로그 자체의 순서';
  }

  @override
  String get catalogSwitcherTitle => '카탈로그';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source 첫 페이지';
  }

  @override
  String get catalogTryAgain => '다시 시도';

  @override
  String catalogVisitWebsite(String source) {
    return '$source 방문';
  }

  @override
  String get collectionActionEdit => '세부 정보 편집';

  @override
  String get collectionFabOpenActions => '추가 옵션 열기';

  @override
  String get collectionFilterAll => '전체';

  @override
  String get collectionOfflineMode => '오프라인 모드';

  @override
  String get collectionSearchHint => '검색';

  @override
  String get collectionSortTooltip => '정렬';

  @override
  String get commonCancel => '취소';

  @override
  String get commonDownloadFailedRetry => '다운로드에 실패했습니다. 다시 시도하려면 두 번 탭하세요.';

  @override
  String get commonError => '오류';

  @override
  String get commonGotIt => '확인';

  @override
  String get commonLoading => '로드 중...';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonUnknown => '알 수 없음';

  @override
  String get guidanceNextStep => '다음';

  @override
  String get guidancePreviousStep => '뒤로';

  @override
  String get guidanceSkip => '건너뛰기';

  @override
  String get helpFaq => '자주 묻는 질문';

  @override
  String get helpFaqNoResults => '일치하는 질문을 찾을 수 없습니다.';

  @override
  String get helpFaqSearchHint => '질문 검색...';

  @override
  String get helpTitle => '도움말';

  @override
  String get monetizationPaywallError => '문제가 발생했습니다. 다시 시도해 주세요.';

  @override
  String get monetizationPaywallPurchaseButton => '잠금 해제';

  @override
  String get monetizationPaywallRestoreButton => '구매 복원';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      '다시 오신 것을 환영해요. 모두 다시 잠금 해제되었어요.';

  @override
  String get monetizationPaywallStoreRetry => '다시 시도';

  @override
  String get monetizationPaywallStoreUnavailable =>
      '구매 옵션을 불러올 수 없습니다. 다시 시도해 주세요.';

  @override
  String get monetizationPaywallSubscribeButton => '구독하기';

  @override
  String get monetizationPaywallSubtitle => '한 번 구매로 영원히 내 것';

  @override
  String get monetizationPaywallTitle => '모두 잠금 해제';

  @override
  String get monetizationRestoreNotFoundToast => '구매 내역 없음';

  @override
  String get monetizationRestorePurchasesAction => '구매 복원';

  @override
  String get monetizationRestoreSuccessToast => '구매가 복원되었습니다';

  @override
  String get monetizationSectionTitle => '프리미엄';

  @override
  String get monetizationStatusFree => '무료';

  @override
  String get monetizationStatusLabel => '상태';

  @override
  String get monetizationStatusUnlocked => '잠금 해제됨';

  @override
  String get monetizationUnlockNudgeBody => '일회성 구매로 모두 잠금 해제하세요.';

  @override
  String get monetizationUnlockNudgeCta => '잠금 해제';

  @override
  String get monetizationUnlockNudgeDismiss => '나중에';

  @override
  String get monetizationUnlockNudgeTitle => '즐거우셨나요?';

  @override
  String get viewerCloseTooltip => '닫기';

  @override
  String get viewerContentsTooltip => '목차';

  @override
  String get viewerNextSectionTooltip => '다음 섹션';

  @override
  String get viewerNextUnitTooltip => '다음 페이지';

  @override
  String get viewerPreviousSectionTooltip => '이전 섹션';

  @override
  String get viewerPreviousUnitTooltip => '이전 페이지';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => '설정';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$total페이지 중 $current페이지';
  }
}
