import 'package:flutter/foundation.dart';

/// The language question's answer on one open source.
///
/// It holds an answer and notifies; the address is composed by
/// [CatalogFilterQuery], which is the only place that knows a source's own
/// token syntax.
class CatalogLanguageFilterController extends ChangeNotifier {
  /// Opens on [initialCode], which is null for the unanswered pill every
  /// source opens with.
  CatalogLanguageFilterController({String? initialCode})
    : _languageCode = initialCode;

  String? _languageCode;

  /// The chosen language, or null when the pill is unanswered.
  ///
  /// Unanswered is the state every source opens in, including the very first
  /// one. The device's locale is the row a picker scrolls to and nothing more.
  String? get languageCode => _languageCode;

  /// Answers the language question, or drops the answer when [code] is null.
  /// Setting the answer it already holds notifies nothing.
  void setLanguage(String? code) {
    if (code == _languageCode) return;
    _languageCode = code;
    notifyListeners();
  }
}
