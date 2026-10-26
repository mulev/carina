// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class CarinaLocalizationsZh extends CarinaLocalizations {
  CarinaLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage => '出现了问题，请重试。';

  @override
  String get collectionActionEdit => '编辑详情';

  @override
  String get commonDownloadFailedRetry => '下载失败。双击以重试。';

  @override
  String get commonError => '错误';

  @override
  String get commonGotIt => '知道了';

  @override
  String get commonLoading => '加载中...';

  @override
  String get commonRetry => '重试';

  @override
  String get commonUnknown => '未知';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class CarinaLocalizationsZhTw extends CarinaLocalizationsZh {
  CarinaLocalizationsZhTw() : super('zh_TW');

  @override
  String get bootstrapErrorSurfaceMessage => '發生了問題，請重試。';

  @override
  String get collectionActionEdit => '編輯詳情';

  @override
  String get commonDownloadFailedRetry => '下載失敗。點兩下以重試。';

  @override
  String get commonError => '錯誤';

  @override
  String get commonGotIt => '知道了';

  @override
  String get commonLoading => '載入中...';

  @override
  String get commonRetry => '重試';

  @override
  String get commonUnknown => '未知';
}
