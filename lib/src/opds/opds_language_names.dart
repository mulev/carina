/// The language names a catalog writes in a title parenthetical, and the ISO
/// 639-1 codes they stand for.
///
/// Three readers: [GutenbergEntryDialect.readTitle] turns a name into a code,
/// [OpdsFeedParser] uses [codes] to decide whether a `<dc:language>` value
/// is one it recognises, and `catalogLanguageName` names an offered code on a
/// filter surface where the device's own list of names is not loaded.
///
/// Dialect data, not a domain rule: the table says how one protocol's
/// catalogues spell a language, and the codes it answers for are exactly the
/// ones a catalog's filters can offer, because the parser filtered them
/// against this same table.
abstract final class OpdsLanguageNames {
  static const Map<String, String> _codeByName = {
    'Afrikaans': 'af',
    'Albanian': 'sq',
    'Arabic': 'ar',
    'Bulgarian': 'bg',
    'Catalan': 'ca',
    'Chinese': 'zh',
    'Czech': 'cs',
    'Danish': 'da',
    'Dutch': 'nl',
    'English': 'en',
    'Esperanto': 'eo',
    'Finnish': 'fi',
    'French': 'fr',
    'German': 'de',
    'Greek': 'el',
    'Hungarian': 'hu',
    'Interlingua': 'ia',
    'Italian': 'it',
    'Japanese': 'ja',
    'Korean': 'ko',
    'Latin': 'la',
    'Norwegian': 'no',
    'Polish': 'pl',
    'Portuguese': 'pt',
    'Romanian': 'ro',
    'Russian': 'ru',
    'Serbian': 'sr',
    'Slovenian': 'sl',
    'Spanish': 'es',
    'Swedish': 'sv',
    'Tagalog': 'tl',
    'Thai': 'th',
    'Turkish': 'tr',
    'Ukrainian': 'uk',
    'Welsh': 'cy',
    'Yiddish': 'yi',
  };

  static final Map<String, String> _nameByCode = {
    for (final entry in _codeByName.entries) entry.value: entry.key,
  };

  /// Every code in the table.
  static final Set<String> codes = _nameByCode.keys.toSet();

  /// The code [name] stands for, or null when this is not a language name.
  ///
  /// Matched exactly: a catalog writes `Dutch`, never `dutch`.
  static String? codeFor(String name) => _codeByName[name];

  /// The English name of [code], or null when the code is not in the table.
  static String? nameFor(String code) => _nameByCode[code];
}
