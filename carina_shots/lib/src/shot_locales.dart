import 'package:flutter/widgets.dart';

/// A locale to capture: the directory name the assets land under, and the app
/// locale to set.
typedef CaptureLocale = ({String code, Locale locale});

/// Resolves a `--locales` value into the locales to capture, in order.
///
/// [spec] is `all` — every entry of [supported], in its order — or a
/// comma-separated list of output codes, kept in the order given. [aliases]
/// maps a `Locale.toString()` to the code a store spells it with; anything
/// absent keeps its language code.
///
/// Throws [ArgumentError] on an empty [supported] list, an empty spec, an
/// unknown code, or a code listed twice, so a typo fails the drive instead of
/// quietly capturing 50 locales out of 51.
List<CaptureLocale> resolveCaptureLocales(
  String spec, {
  required List<Locale> supported,
  Map<String, String> aliases = const {},
}) {
  if (supported.isEmpty) {
    throw ArgumentError.value(
      supported,
      'supported',
      'the app supports no locale, so there is nothing to capture',
    );
  }
  final all = <String, Locale>{};
  for (final locale in supported) {
    final code = aliases[locale.toString()] ?? locale.languageCode;
    final clash = all[code];
    if (clash != null) {
      throw ArgumentError.value(
        code,
        'supported',
        'both $clash and $locale would be captured as "$code"; give one of '
            'them an alias, or the second would overwrite the first',
      );
    }
    all[code] = locale;
  }

  if (spec.trim() == 'all') {
    return [
      for (final entry in all.entries) (code: entry.key, locale: entry.value),
    ];
  }

  final requested = spec
      .split(',')
      .map((code) => code.trim().toLowerCase())
      .where((code) => code.isNotEmpty)
      .toList();
  if (requested.isEmpty) {
    throw ArgumentError.value(spec, 'spec', 'no locale codes');
  }

  final seen = <String>{};
  return [
    for (final code in requested)
      if (!seen.add(code))
        throw ArgumentError.value(code, 'spec', 'listed twice')
      else
        (
          code: code,
          locale:
              all[code] ??
              (throw ArgumentError.value(
                code,
                'spec',
                'not a locale this app captures; it ships '
                    '${all.keys.join(', ')}',
              )),
        ),
  ];
}
