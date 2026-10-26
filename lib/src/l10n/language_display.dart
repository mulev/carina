import 'package:flutter/widgets.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';

/// Full, human-readable language name for [code] (e.g. `nl` -> `Dutch`).
///
/// Prefers the device-localized name; an unknown code, or a missing
/// `LocaleNames` delegate, returns the raw code rather than a wrong label.
String localizedLanguageName(BuildContext context, String code) =>
    LocaleNames.of(context)?.nameOf(code) ?? code;

/// Short uppercase chip label for a language code (e.g. `pt-BR` -> `PT`).
String shortLanguageLabel(String code) =>
    code.split(RegExp('[-_]')).first.toUpperCase();
