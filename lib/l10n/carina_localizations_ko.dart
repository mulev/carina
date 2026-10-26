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
}
