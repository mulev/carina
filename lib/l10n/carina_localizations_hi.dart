// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class CarinaLocalizationsHi extends CarinaLocalizations {
  CarinaLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'कुछ गलत हो गया। कृपया फिर से प्रयास करें।';

  @override
  String get collectionActionEdit => 'विवरण संपादित करें';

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
