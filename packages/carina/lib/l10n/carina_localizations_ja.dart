// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class CarinaLocalizationsJa extends CarinaLocalizations {
  CarinaLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'それでも追加';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '「$title」を開く';
  }

  @override
  String get acquisitionDuplicateSheetBody => 'このアイテムはコレクション内の既存のアイテムと一致します。';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'このアイテムはすでにコレクションにあります。';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'このアイテムはすでにコレクションにある可能性があります。';

  @override
  String get acquisitionDuplicateSheetTitle => 'すでにコレクションにあります';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'プラットフォームはサポートされていません';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      '設定でストレージ権限を有効にしてください';

  @override
  String get acquisitionPermissionStorageRequired => 'アイテムを追加するにはストレージ権限が必要です';

  @override
  String get bootstrapErrorSurfaceMessage => '問題が発生しました。もう一度お試しください。';

  @override
  String get catalogAddSourceAction => '追加';

  @override
  String get catalogAddSourceHint => 'アドレス';

  @override
  String get catalogAddSourceTitle => 'カタログを追加';

  @override
  String get catalogAddSourceUnreachable => 'そのアドレスからの応答はありませんでした。';

  @override
  String get catalogAxisAuthor => '著者';

  @override
  String get catalogAxisLanguage => '言語';

  @override
  String get catalogAxisSubject => '主題';

  @override
  String get catalogBackToFrontPage => 'トップページに戻る';

  @override
  String get catalogCancelSearch => '検索をキャンセル';

  @override
  String get catalogClearSearch => '検索をクリア';

  @override
  String get catalogDropKind => '種類を解除';

  @override
  String get catalogDropLanguage => '言語を解除';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$sourceには$kindがあり、$languageのアイテムもあります。ただし、その両方にあてはまるものはありません。';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return '$languageの$kindはありません';
  }

  @override
  String get catalogErrorNetwork => '接続を確認してもう一度お試しください。';

  @override
  String catalogFailBusy(String source) {
    return '$source は今混み合っています。';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source に $what はもうありません。';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source は $what を開きませんでした。';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source はサインインを求めていますが、このアプリはまだ対応できません。';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host の応答は このアプリが読めない形式でした。';
  }

  @override
  String get catalogFrontPage => 'トップページ';

  @override
  String get catalogGroupEverythingElse => 'その他';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この画面の$count件、$axis別',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return '$crumbには何もありません。';
  }

  @override
  String get catalogMoreFromSource => 'このカタログの関連項目';

  @override
  String get catalogMoreInformation => '詳細情報';

  @override
  String get catalogNothingToAcquire => 'ダウンロード可能なフォーマットがありません';

  @override
  String catalogNothingToShow(String source) {
    return '$sourceは表示できるものを公開していません。';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source はこれを $format 形式でのみ公開しています。この形式はこのアプリでは開けません。';
  }

  @override
  String get catalogOtherFormats => 'ほかの形式';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'このアプリはこの画面のアイテムだけを絞り込みます。カタログの他の部分は変わりません。';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source 自身が絞り込むため、カタログ全体が対象になります。';
  }

  @override
  String get catalogPillAnyKind => 'すべて';

  @override
  String get catalogPillAnyLanguage => 'すべての言語';

  @override
  String catalogPillKindAnswer(String kind) {
    return '種類 · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return '言語 · $language';
  }

  @override
  String get catalogRemoveSource => '削除';

  @override
  String catalogResultsFor(String query) {
    return '「$query」の検索結果';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · 今日は応答がありません';
  }

  @override
  String get catalogSearchHint => 'このカタログを検索';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return '$sourceに「$query」に一致するものはありません。';
  }

  @override
  String get catalogSearchTooltip => '検索';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source はすでにリストにあります';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'この画面に$total件中$n件',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb・$count';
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
      'wayIn': '$sourceの$languageのアイテム（$wayIn）',
      'crumb': '$crumb・カタログによると$languageのみ',
      'search': '$sourceが$kindから「$query」を検索しました',
      'other': '言語もファイル形式も1種類だけ——カタログ自身がそう伝えています。',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn・カタログ自身の並び順';
  }

  @override
  String get catalogSwitcherTitle => 'カタログ';

  @override
  String catalogTrailFrontPage(String source) {
    return '$source のトップページ';
  }

  @override
  String get catalogTryAgain => '再試行';

  @override
  String catalogVisitWebsite(String source) {
    return '$source を開く';
  }

  @override
  String get collectionActionEdit => '詳細を編集';

  @override
  String get collectionFabOpenActions => '追加オプションを開く';

  @override
  String get collectionFilterAll => 'すべて';

  @override
  String get collectionOfflineMode => 'オフラインモード';

  @override
  String get collectionSearchHint => '検索';

  @override
  String get collectionSortTooltip => '並べ替え';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonDownloadFailedRetry => 'ダウンロードに失敗しました。ダブルタップで再試行します。';

  @override
  String get commonError => 'エラー';

  @override
  String get commonGotIt => '了解';

  @override
  String get commonLoading => '読み込み中...';

  @override
  String get commonRetry => '再試行';

  @override
  String get commonUnknown => '不明';

  @override
  String get guidanceNextStep => '次へ';

  @override
  String get guidancePreviousStep => '戻る';

  @override
  String get guidanceSkip => 'スキップ';

  @override
  String get helpFaq => 'よくある質問';

  @override
  String get helpFaqNoResults => '一致する質問が見つかりません。';

  @override
  String get helpFaqSearchHint => '質問を検索...';

  @override
  String get helpTitle => 'ヘルプ';

  @override
  String get monetizationPaywallError => '問題が発生しました。もう一度お試しください。';

  @override
  String get monetizationPaywallPurchaseButton => 'アンロック';

  @override
  String get monetizationPaywallRestoreButton => '購入を復元';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'おかえりなさい。すべて再びアンロックされました。';

  @override
  String get monetizationPaywallStoreRetry => '再試行';

  @override
  String get monetizationPaywallStoreUnavailable =>
      '購入オプションを読み込めませんでした。もう一度お試しください。';

  @override
  String get monetizationPaywallSubscribeButton => '登録する';

  @override
  String get monetizationPaywallSubtitle => '一度の購入で、ずっとあなたのもの';

  @override
  String get monetizationPaywallTitle => 'すべてをアンロック';

  @override
  String get monetizationRestoreNotFoundToast => '購入が見つかりません';

  @override
  String get monetizationRestorePurchasesAction => '購入を復元';

  @override
  String get monetizationRestoreSuccessToast => '購入が復元されました';

  @override
  String get monetizationSectionTitle => 'プレミアム';

  @override
  String get monetizationStatusFree => '無料';

  @override
  String get monetizationStatusLabel => 'ステータス';

  @override
  String get monetizationStatusUnlocked => 'ロック解除済み';

  @override
  String get monetizationUnlockNudgeBody => '一回限りの購入で、すべてをアンロックできます。';

  @override
  String get monetizationUnlockNudgeCta => 'アンロック';

  @override
  String get monetizationUnlockNudgeDismiss => '今は不要';

  @override
  String get monetizationUnlockNudgeTitle => '楽しめましたか？';

  @override
  String get viewerCloseTooltip => '閉じる';

  @override
  String get viewerContentsTooltip => '目次';

  @override
  String get viewerNextSectionTooltip => '次のセクション';

  @override
  String get viewerNextUnitTooltip => '次のページ';

  @override
  String get viewerPreviousSectionTooltip => '前のセクション';

  @override
  String get viewerPreviousUnitTooltip => '前のページ';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => '設定';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return '$totalページ中$currentページ';
  }
}
