// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class CarinaLocalizationsTh extends CarinaLocalizations {
  CarinaLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'เกิดข้อผิดพลาด โปรดลองใหม่อีกครั้ง';

  @override
  String get collectionActionEdit => 'แก้ไขรายละเอียด';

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
