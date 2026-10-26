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
}
