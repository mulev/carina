// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class CarinaLocalizationsKo extends CarinaLocalizations {
  CarinaLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage => '문제가 발생했습니다. 다시 시도해 주세요.';

  @override
  String get collectionActionEdit => '세부 정보 편집';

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
