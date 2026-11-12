// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class CarinaLocalizationsZh extends CarinaLocalizations {
  CarinaLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => '仍然添加';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '打开《$title》';
  }

  @override
  String get acquisitionDuplicateSheetBody => '此项目与您收藏中已有的一项相同。';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence => '此项目已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence => '此项目可能已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetTitle => '已在您的收藏中';

  @override
  String get acquisitionPermissionPlatformNotSupported => '平台不受支持';

  @override
  String get acquisitionPermissionStorageEnableInSettings => '请在设置中启用存储权限';

  @override
  String get acquisitionPermissionStorageRequired => '添加项目需要存储权限';

  @override
  String get bootstrapErrorSurfaceMessage => '出现了问题，请重试。';

  @override
  String get catalogAddSourceAction => '添加';

  @override
  String get catalogAddSourceHint => '地址';

  @override
  String get catalogAddSourceTitle => '添加目录';

  @override
  String get catalogAddSourceUnreachable => '该地址没有响应。';

  @override
  String get catalogAxisAuthor => '作者';

  @override
  String get catalogAxisLanguage => '语言';

  @override
  String get catalogAxisSubject => '主题';

  @override
  String get catalogBackToFrontPage => '返回首页';

  @override
  String get catalogCancelSearch => '取消搜索';

  @override
  String get catalogClearSearch => '清除搜索';

  @override
  String get catalogDropKind => '取消类型';

  @override
  String get catalogDropLanguage => '取消语言';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source 有$kind，也有$language的书，但没有两者兼具的。';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '没有$language的$kind';
  }

  @override
  String get catalogErrorNetwork => '请检查网络连接后重试。';

  @override
  String catalogFailBusy(String source) {
    return '$source 现在很忙。';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source 上已经没有$what了。';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source 没有打开$what。';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source 要求登录，此应用暂时还不支持。';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host 的回应此应用无法读取。';
  }

  @override
  String get catalogFrontPage => '首页';

  @override
  String get catalogGroupEverythingElse => '其他';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本屏幕的 $count 个项目，按$axis分组',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb 中没有内容。';
  }

  @override
  String get catalogMoreFromSource => '此书目中的更多内容';

  @override
  String get catalogMoreInformation => '更多信息';

  @override
  String get catalogNothingToAcquire => '没有可用的下载格式';

  @override
  String catalogNothingToShow(String source) {
    return '$source没有发布可显示的内容。';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source 只以 $format 格式发布了这个项目，此应用无法打开该格式。';
  }

  @override
  String get catalogOtherFormats => '其他格式';

  @override
  String get catalogPickerHeaderAppAnswers => '此应用只筛选本页的项目，书目的其余部分不变。';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source 自己处理这个条件，因此整个书目都会被筛选。';
  }

  @override
  String get catalogPillAnyKind => '全部';

  @override
  String get catalogPillAnyLanguage => '所有语言';

  @override
  String catalogPillKindAnswer(String kind) {
    return '类型 · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return '语言 · $language';
  }

  @override
  String get catalogRemoveSource => '移除';

  @override
  String catalogResultsFor(String query) {
    return '“$query”的搜索结果';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · 今天没有响应';
  }

  @override
  String get catalogSearchHint => '搜索此目录';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source中没有与“$query”匹配的内容。';
  }

  @override
  String get catalogSearchTooltip => '搜索';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source 已在您的列表中';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '本屏显示 $total 项中的 $n 项',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb·$count';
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
      'wayIn': '$source中$language项目：$wayIn',
      'crumb': '$crumb·据目录，仅$language',
      'search': '$source在$kind中搜索了“$query”',
      'other': '一种语言、一种文件类型：目录自己这么说。',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn·目录自己的排序';
  }

  @override
  String get catalogSwitcherTitle => '书库';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source 首页';
  }

  @override
  String get catalogTryAgain => '重试';

  @override
  String catalogVisitWebsite(String source) {
    return '访问 $source';
  }

  @override
  String get collectionActionEdit => '编辑详情';

  @override
  String get collectionFabOpenActions => '打开添加选项';

  @override
  String get collectionFilterAll => '全部';

  @override
  String get collectionOfflineMode => '离线模式';

  @override
  String get collectionSearchHint => '搜索';

  @override
  String get collectionSortTooltip => '排序';

  @override
  String get commonCancel => '取消';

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

  @override
  String get guidanceNextStep => '下一步';

  @override
  String get guidancePreviousStep => '返回';

  @override
  String get guidanceSkip => '跳过';

  @override
  String get helpFaq => '常见问题';

  @override
  String get helpFaqNoResults => '未找到匹配的问题。';

  @override
  String get helpFaqSearchHint => '搜索问题...';

  @override
  String get helpTitle => '帮助';

  @override
  String get monetizationPaywallError => '出现了问题，请重试。';

  @override
  String get monetizationPaywallPurchaseButton => '解锁';

  @override
  String get monetizationPaywallRestoreButton => '恢复购买';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast => '欢迎回来。全部内容已重新解锁。';

  @override
  String get monetizationPaywallStoreRetry => '重试';

  @override
  String get monetizationPaywallStoreUnavailable => '无法加载购买选项。请重试。';

  @override
  String get monetizationPaywallSubscribeButton => '订阅';

  @override
  String get monetizationPaywallSubtitle => '一次购买，永久拥有';

  @override
  String get monetizationPaywallTitle => '解锁全部';

  @override
  String get monetizationRestoreNotFoundToast => '未找到购买记录';

  @override
  String get monetizationRestorePurchasesAction => '恢复购买';

  @override
  String get monetizationRestoreSuccessToast => '购买已恢复';

  @override
  String get monetizationSectionTitle => '高级版';

  @override
  String get monetizationStatusFree => '免费';

  @override
  String get monetizationStatusLabel => '状态';

  @override
  String get monetizationStatusUnlocked => '已解锁';

  @override
  String get monetizationUnlockNudgeBody => '一次购买即可解锁全部。';

  @override
  String get monetizationUnlockNudgeCta => '解锁';

  @override
  String get monetizationUnlockNudgeDismiss => '暂不';

  @override
  String get monetizationUnlockNudgeTitle => '喜欢吗？';

  @override
  String get viewerCloseTooltip => '关闭';

  @override
  String get viewerContentsTooltip => '目录';

  @override
  String get viewerNextSectionTooltip => '下一节';

  @override
  String get viewerNextUnitTooltip => '下一页';

  @override
  String get viewerPreviousSectionTooltip => '上一节';

  @override
  String get viewerPreviousUnitTooltip => '上一页';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => '设置';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '第 $current 页，共 $total 页';
  }
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class CarinaLocalizationsZhTw extends CarinaLocalizationsZh {
  CarinaLocalizationsZhTw() : super('zh_TW');

  @override
  String get acquisitionDuplicateAddAnyway => '仍然新增';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '開啟《$title》';
  }

  @override
  String get acquisitionDuplicateSheetBody => '此項目與您收藏中已有的一項相同。';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence => '此項目已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence => '此項目可能已在您的收藏中。';

  @override
  String get acquisitionDuplicateSheetTitle => '已在您的收藏中';

  @override
  String get acquisitionPermissionPlatformNotSupported => '不支援此平台';

  @override
  String get acquisitionPermissionStorageEnableInSettings => '請在設定中啟用儲存空間權限';

  @override
  String get acquisitionPermissionStorageRequired => '新增項目需要儲存空間權限';

  @override
  String get bootstrapErrorSurfaceMessage => '發生了問題，請重試。';

  @override
  String get catalogAddSourceAction => '新增';

  @override
  String get catalogAddSourceHint => '位址';

  @override
  String get catalogAddSourceTitle => '新增目錄';

  @override
  String get catalogAddSourceUnreachable => '該位址沒有回應。';

  @override
  String get catalogAxisAuthor => '作者';

  @override
  String get catalogAxisLanguage => '語言';

  @override
  String get catalogAxisSubject => '主題';

  @override
  String get catalogBackToFrontPage => '返回首頁';

  @override
  String get catalogCancelSearch => '取消搜尋';

  @override
  String get catalogClearSearch => '清除搜尋';

  @override
  String get catalogDropKind => '清除類型';

  @override
  String get catalogDropLanguage => '清除語言';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source 有$kind，也有$language的書，但沒有同時符合兩者的。';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '找不到$language的$kind';
  }

  @override
  String get catalogErrorNetwork => '請檢查網路連線後重試。';

  @override
  String catalogFailBusy(String source) {
    return '$source 目前忙碌中。';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source 已經沒有$what了。';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source 沒有開啟$what。';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source 要求登入，此應用程式目前還無法提供。';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host 的回應此應用程式無法讀取。';
  }

  @override
  String get catalogFrontPage => '首頁';

  @override
  String get catalogGroupEverythingElse => '其他';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '本畫面的 $count 個項目，依$axis分組',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumb 裡沒有任何內容。';
  }

  @override
  String get catalogMoreFromSource => '此書目中的更多內容';

  @override
  String get catalogMoreInformation => '更多資訊';

  @override
  String get catalogNothingToAcquire => '沒有可用的下載格式';

  @override
  String catalogNothingToShow(String source) {
    return '$source沒有發布可顯示的內容。';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source 只以 $format 格式發布這個項目，此應用程式無法開啟該格式。';
  }

  @override
  String get catalogOtherFormats => '其他格式';

  @override
  String get catalogPickerHeaderAppAnswers => '此應用程式只篩選本畫面的項目，書目的其他部分不變。';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source 會自行處理這個條件，因此整個書目都會篩選。';
  }

  @override
  String get catalogPillAnyKind => '全部';

  @override
  String get catalogPillAnyLanguage => '所有語言';

  @override
  String catalogPillKindAnswer(String kind) {
    return '類型 · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return '語言 · $language';
  }

  @override
  String get catalogRemoveSource => '移除';

  @override
  String catalogResultsFor(String query) {
    return '「$query」的搜尋結果';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · 今天沒有回應';
  }

  @override
  String get catalogSearchHint => '搜尋此目錄';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$source中沒有與「$query」相符的內容。';
  }

  @override
  String get catalogSearchTooltip => '搜尋';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source 已在您的清單中';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '本畫面顯示 $total 項中的 $n 項',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb·$count';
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
      'wayIn': '$source的$language項目：$wayIn',
      'crumb': '$crumb·根據目錄，僅限$language',
      'search': '$source在$kind中搜尋了「$query」',
      'other': '一種語言、一種檔案類型：目錄自己這麼說。',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn·目錄本身的排序';
  }

  @override
  String get catalogSwitcherTitle => '書庫';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source 首頁';
  }

  @override
  String get catalogTryAgain => '重試';

  @override
  String catalogVisitWebsite(String source) {
    return '前往 $source';
  }

  @override
  String get collectionActionEdit => '編輯詳情';

  @override
  String get collectionFabOpenActions => '開啟新增選項';

  @override
  String get collectionFilterAll => '全部';

  @override
  String get collectionOfflineMode => '離線模式';

  @override
  String get collectionSearchHint => '搜尋';

  @override
  String get collectionSortTooltip => '排序';

  @override
  String get commonCancel => '取消';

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

  @override
  String get guidanceNextStep => '下一步';

  @override
  String get guidancePreviousStep => '返回';

  @override
  String get guidanceSkip => '略過';

  @override
  String get helpFaq => '常見問題';

  @override
  String get helpFaqNoResults => '未找到符合的問題。';

  @override
  String get helpFaqSearchHint => '搜尋問題...';

  @override
  String get helpTitle => '說明';

  @override
  String get monetizationPaywallError => '發生了問題，請重試。';

  @override
  String get monetizationPaywallPurchaseButton => '解鎖';

  @override
  String get monetizationPaywallRestoreButton => '恢復購買';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast => '歡迎回來。所有內容已重新解鎖。';

  @override
  String get monetizationPaywallStoreRetry => '重試';

  @override
  String get monetizationPaywallStoreUnavailable => '無法載入購買選項。請重試。';

  @override
  String get monetizationPaywallSubscribeButton => '訂閱';

  @override
  String get monetizationPaywallSubtitle => '一次購買，永久擁有';

  @override
  String get monetizationPaywallTitle => '解鎖全部';

  @override
  String get monetizationRestoreNotFoundToast => '找不到購買記錄';

  @override
  String get monetizationRestorePurchasesAction => '恢復購買';

  @override
  String get monetizationRestoreSuccessToast => '購買已恢復';

  @override
  String get monetizationSectionTitle => '進階版';

  @override
  String get monetizationStatusFree => '免費';

  @override
  String get monetizationStatusLabel => '狀態';

  @override
  String get monetizationStatusUnlocked => '已解鎖';

  @override
  String get monetizationUnlockNudgeBody => '一次購買即可解鎖全部。';

  @override
  String get monetizationUnlockNudgeCta => '解鎖';

  @override
  String get monetizationUnlockNudgeDismiss => '暫不';

  @override
  String get monetizationUnlockNudgeTitle => '喜歡嗎？';

  @override
  String get viewerCloseTooltip => '關閉';

  @override
  String get viewerContentsTooltip => '目錄';

  @override
  String get viewerNextSectionTooltip => '下一節';

  @override
  String get viewerNextUnitTooltip => '下一頁';

  @override
  String get viewerPreviousSectionTooltip => '上一節';

  @override
  String get viewerPreviousUnitTooltip => '上一頁';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => '設定';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '第 $current 頁，共 $total 頁';
  }
}
