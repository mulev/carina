// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class CarinaLocalizationsHi extends CarinaLocalizations {
  CarinaLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'फिर भी जोड़ें';

  @override
  String acquisitionDuplicateOpen(String title) {
    return '\"$title\" खोलें';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'यह आइटम आपके संग्रह में पहले से मौजूद एक आइटम से मेल खाता है।';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'यह आइटम पहले से ही आपके संग्रह में है।';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'यह आइटम शायद पहले से ही आपके संग्रह में है।';

  @override
  String get acquisitionDuplicateSheetTitle => 'पहले से आपके संग्रह में है';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'प्लेटफ़ॉर्म समर्थित नहीं है';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'कृपया सेटिंग में स्टोरेज अनुमति सक्षम करें';

  @override
  String get acquisitionPermissionStorageRequired =>
      'आइटम जोड़ने के लिए स्टोरेज अनुमति आवश्यक है';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'कुछ गलत हो गया। कृपया फिर से प्रयास करें।';

  @override
  String get collectionActionEdit => 'विवरण संपादित करें';

  @override
  String get collectionFabOpenActions => 'जोड़ने के विकल्प खोलें';

  @override
  String get collectionFilterAll => 'सभी';

  @override
  String get collectionOfflineMode => 'ऑफ़लाइन मोड';

  @override
  String get collectionSearchHint => 'खोजें';

  @override
  String get collectionSortTooltip => 'क्रमबद्ध करें';

  @override
  String get commonDownloadFailedRetry =>
      'डाउनलोड विफल रहा. पुनः प्रयास के लिए दो बार टैप करें.';

  @override
  String get commonError => 'त्रुटि';

  @override
  String get commonGotIt => 'समझ गया';

  @override
  String get commonLoading => 'लोड हो रहा है...';

  @override
  String get commonRetry => 'पुनः प्रयास करें';

  @override
  String get commonUnknown => 'अज्ञात';
}
