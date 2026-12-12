/// URL parameter names whose values must never reach a log.
const _sensitiveNames = 'key|api_key|apikey|access_token|token|signature';

/// Matches a `name=value` pair whose name ends with one of [_sensitiveNames].
///
/// The value runs to the next `&`, `#`, or whitespace, so surrounding
/// parameters and prose survive. A separator before the name is allowed, so
/// prefixed spellings — `app_key`, `refresh_token`, `x-api_key` — are covered
/// too. The lookbehind keeps names that merely *end* with a sensitive word out
/// of the match (`monkey=`, `subtoken=`); names that merely *start* with one,
/// such as `keyword=`, cannot match anyway because the `=` has to follow
/// immediately.
final _secretAssignment = RegExp(
  '(?<![A-Za-z0-9])($_sensitiveNames)=[^&#\\s]*',
  caseSensitive: false,
);

/// Replaces the value of every sensitive URL parameter in [text] with
/// `REDACTED`, leaving everything else untouched.
///
/// `CarinaLogger` applies this to every message and error it handles, so
/// request URLs can be logged as-is. Individual call sites must not redact by
/// hand.
String redactSecrets(String text) {
  if (!text.contains('=')) return text;
  return text.replaceAllMapped(
    _secretAssignment,
    (match) => '${match[1]}=REDACTED',
  );
}
