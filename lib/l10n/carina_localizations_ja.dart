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
}
