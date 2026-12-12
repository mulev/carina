import 'package:flutter/widgets.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';

import '../opds/opds_language_names.dart';

/// Full, human-readable language name for [code] (e.g. `nl` -> `Dutch`).
///
/// Prefers the device-localized name; an unknown code, or a missing
/// `LocaleNames` delegate, returns the raw code rather than a wrong label.
String localizedLanguageName(BuildContext context, String code) =>
    LocaleNames.of(context)?.nameOf(code) ?? code;

/// The name of [code] on a catalog's own filter surfaces — the pill, the
/// picker, the status line and the empty state.
///
/// The device's own list of language names first, and behind it the English
/// name the catalog itself writes ([OpdsLanguageNames]), which is the table
/// the offered codes were parsed against in the first place. A code neither
/// knows comes back as itself.
///
/// Why this differs from [localizedLanguageName]: a filter surface names a
/// language the reader is being asked to choose between, so a bare `fr` is
/// not an answer to the question. `LocaleNames` reads a bundled asset, and a
/// delegate that loads late draws nothing for a frame, so a screen mounted on
/// an app's own synchronous delegate list has no device names to read — and
/// must still name the language.
String catalogLanguageName(BuildContext context, String code) =>
    LocaleNames.of(context)?.nameOf(code) ??
    OpdsLanguageNames.nameFor(code) ??
    code;

/// Short uppercase chip label for a language code (e.g. `pt-BR` -> `PT`).
String shortLanguageLabel(String code) =>
    code.split(RegExp('[-_]')).first.toUpperCase();
