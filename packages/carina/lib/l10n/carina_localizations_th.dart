// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class CarinaLocalizationsTh extends CarinaLocalizations {
  CarinaLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'เพิ่มอยู่ดี';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'เปิด \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'รายการนี้ตรงกับรายการที่มีอยู่ในคอลเลกชันของคุณแล้ว';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'รายการนี้มีอยู่ในคอลเลกชันของคุณแล้ว';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'รายการนี้อาจมีอยู่ในคอลเลกชันของคุณแล้ว';

  @override
  String get acquisitionDuplicateSheetTitle => 'มีอยู่ในคอลเลกชันของคุณแล้ว';

  @override
  String get acquisitionPermissionPlatformNotSupported => 'ไม่รองรับแพลตฟอร์ม';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'โปรดเปิดใช้สิทธิ์การจัดเก็บข้อมูลในการตั้งค่า';

  @override
  String get acquisitionPermissionStorageRequired =>
      'ต้องการสิทธิ์การจัดเก็บข้อมูลเพื่อเพิ่มรายการ';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'เกิดข้อผิดพลาด โปรดลองใหม่อีกครั้ง';

  @override
  String get catalogAddSourceAction => 'เพิ่ม';

  @override
  String get catalogAddSourceHint => 'ที่อยู่';

  @override
  String get catalogAddSourceTitle => 'เพิ่มแคตตาล็อก';

  @override
  String get catalogAddSourceUnreachable => 'ที่อยู่นี้ไม่ตอบสนอง';

  @override
  String get catalogAxisAuthor => 'ผู้แต่ง';

  @override
  String get catalogAxisLanguage => 'ภาษา';

  @override
  String get catalogAxisSubject => 'หัวเรื่อง';

  @override
  String get catalogBackToFrontPage => 'กลับไปหน้าแรก';

  @override
  String get catalogCancelSearch => 'ยกเลิกการค้นหา';

  @override
  String get catalogClearSearch => 'ล้างการค้นหา';

  @override
  String get catalogDropKind => 'เอาประเภทออก';

  @override
  String get catalogDropLanguage => 'เอาภาษาออก';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return '$source มี$kind และมีรายการภาษา$language แต่ไม่มีเล่มใดที่เป็นทั้งสองอย่าง';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'ไม่มี$kindภาษา$language';
  }

  @override
  String get catalogErrorNetwork => 'ตรวจสอบการเชื่อมต่อแล้วลองอีกครั้ง';

  @override
  String catalogFailBusy(String source) {
    return '$source กำลังไม่ว่างในขณะนี้';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source ไม่มี $what อีกต่อไป';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source ไม่ได้เปิด $what';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source ขอให้ลงชื่อเข้าใช้ ซึ่งแอปนี้ยังทำไม่ได้';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host ตอบกลับมาด้วยสิ่งที่แอปนี้อ่านไม่ได้';
  }

  @override
  String get catalogFrontPage => 'หน้าแรก';

  @override
  String get catalogGroupEverythingElse => 'อื่น ๆ ทั้งหมด';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count รายการบนหน้าจอนี้ จัดกลุ่มตาม$axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'ไม่มีอะไรใน $crumb';
  }

  @override
  String get catalogMoreFromSource => 'เพิ่มเติมจากแคตตาล็อกนี้';

  @override
  String get catalogMoreInformation => 'ข้อมูลเพิ่มเติม';

  @override
  String get catalogNothingToAcquire => 'ไม่มีรูปแบบดาวน์โหลดที่ใช้งานได้';

  @override
  String catalogNothingToShow(String source) {
    return '$source ไม่ได้เผยแพร่สิ่งใดให้แสดง';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source เผยแพร่รายการนี้ในรูปแบบ $format เท่านั้น ซึ่งแอปนี้เปิดไม่ได้';
  }

  @override
  String get catalogOtherFormats => 'รูปแบบอื่น';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'แอปนี้กรองเฉพาะรายการบนหน้าจอนี้ ส่วนที่เหลือของแคตตาล็อกไม่เปลี่ยนแปลง';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source ตอบคำถามนี้เอง จึงกรองทั้งแคตตาล็อก';
  }

  @override
  String get catalogPillAnyKind => 'ทุกอย่าง';

  @override
  String get catalogPillAnyLanguage => 'ทุกภาษา';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'ประเภท · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'ภาษา · $language';
  }

  @override
  String get catalogRemoveSource => 'นำออก';

  @override
  String catalogResultsFor(String query) {
    return 'ผลลัพธ์สำหรับ “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · วันนี้ไม่ตอบสนอง';
  }

  @override
  String get catalogSearchHint => 'ค้นหาในแค็ตตาล็อกนี้';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'ไม่มีอะไรใน $source ที่ตรงกับ “$query”';
  }

  @override
  String get catalogSearchTooltip => 'ค้นหา';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source อยู่ในรายการของคุณแล้ว';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n จาก $total บนหน้าจอนี้',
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
      'wayIn': 'รายการภาษา$languageจาก $source ใน $wayIn',
      'crumb': '$crumb · เฉพาะภาษา$language ตามที่แคตตาล็อกระบุ',
      'search': '$source ค้นหา “$query” ใน$kindของตน',
      'other': 'ภาษาเดียว ชนิดไฟล์เดียว: แคตตาล็อกบอกไว้เอง',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · ลำดับของแคตตาล็อกเอง';
  }

  @override
  String get catalogSwitcherTitle => 'แคตตาล็อก';

  @override
  String catalogTrailFrontPage(String source) {
    return 'หน้าแรกของ $source';
  }

  @override
  String get catalogTryAgain => 'ลองอีกครั้ง';

  @override
  String catalogVisitWebsite(String source) {
    return 'ไปที่ $source';
  }

  @override
  String get collectionActionEdit => 'แก้ไขรายละเอียด';

  @override
  String get collectionFabOpenActions => 'เปิดตัวเลือกการเพิ่ม';

  @override
  String get collectionFilterAll => 'ทั้งหมด';

  @override
  String get collectionOfflineMode => 'โหมดออฟไลน์';

  @override
  String get collectionSearchHint => 'ค้นหา';

  @override
  String get collectionSortTooltip => 'จัดเรียง';

  @override
  String get commonCancel => 'ยกเลิก';

  @override
  String get commonDownloadFailedRetry =>
      'ดาวน์โหลดไม่สำเร็จ แตะสองครั้งเพื่อลองใหม่';

  @override
  String get commonError => 'ข้อผิดพลาด';

  @override
  String get commonGotIt => 'เข้าใจแล้ว';

  @override
  String get commonLoading => 'กำลังโหลด...';

  @override
  String get commonRetry => 'ลองใหม่';

  @override
  String get commonUnknown => 'ไม่ทราบ';

  @override
  String get guidanceNextStep => 'ถัดไป';

  @override
  String get guidancePreviousStep => 'ย้อนกลับ';

  @override
  String get guidanceSkip => 'ข้าม';

  @override
  String get helpFaq => 'คำถามที่พบบ่อย';

  @override
  String get helpFaqNoResults => 'ไม่พบคำถามที่ตรงกัน';

  @override
  String get helpFaqSearchHint => 'ค้นหาคำถาม...';

  @override
  String get helpTitle => 'ช่วยเหลือ';

  @override
  String get monetizationPaywallError => 'เกิดข้อผิดพลาด โปรดลองใหม่อีกครั้ง';

  @override
  String get monetizationPaywallPurchaseButton => 'ปลดล็อก';

  @override
  String get monetizationPaywallRestoreButton => 'กู้คืนการซื้อ';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'ยินดีต้อนรับกลับมา ทุกอย่างปลดล็อกอีกครั้งแล้ว';

  @override
  String get monetizationPaywallStoreRetry => 'ลองอีกครั้ง';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'ไม่สามารถโหลดตัวเลือกการซื้อได้ กรุณาลองอีกครั้ง';

  @override
  String get monetizationPaywallSubscribeButton => 'สมัครสมาชิก';

  @override
  String get monetizationPaywallSubtitle => 'ซื้อครั้งเดียว เป็นของคุณตลอดไป';

  @override
  String get monetizationPaywallTitle => 'ปลดล็อกทุกอย่าง';

  @override
  String get monetizationRestoreNotFoundToast => 'ไม่พบการซื้อ';

  @override
  String get monetizationRestorePurchasesAction => 'กู้คืนการซื้อ';

  @override
  String get monetizationRestoreSuccessToast => 'กู้คืนการซื้อสำเร็จ';

  @override
  String get monetizationSectionTitle => 'พรีเมียม';

  @override
  String get monetizationStatusFree => 'ฟรี';

  @override
  String get monetizationStatusLabel => 'สถานะ';

  @override
  String get monetizationStatusUnlocked => 'ปลดล็อกแล้ว';

  @override
  String get monetizationUnlockNudgeBody =>
      'ปลดล็อกทุกอย่างด้วยการซื้อครั้งเดียว';

  @override
  String get monetizationUnlockNudgeCta => 'ปลดล็อก';

  @override
  String get monetizationUnlockNudgeDismiss => 'ไม่ใช่ตอนนี้';

  @override
  String get monetizationUnlockNudgeTitle => 'ชอบไหม?';

  @override
  String get viewerCloseTooltip => 'ปิด';

  @override
  String get viewerContentsTooltip => 'สารบัญ';

  @override
  String get viewerNextSectionTooltip => 'ส่วนถัดไป';

  @override
  String get viewerNextUnitTooltip => 'หน้าถัดไป';

  @override
  String get viewerPreviousSectionTooltip => 'ส่วนก่อนหน้า';

  @override
  String get viewerPreviousUnitTooltip => 'หน้าก่อนหน้า';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'การตั้งค่า';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'หน้า $current จาก $total';
  }
}
