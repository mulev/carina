import 'dart:convert';
import 'dart:io';

/// Reads all of stdin as UTF-8, which is what the `-` source means.
String readAllStdin() {
  final bytes = <int>[];
  for (
    var byte = stdin.readByteSync();
    byte >= 0;
    byte = stdin.readByteSync()
  ) {
    bytes.add(byte);
  }
  return utf8.decode(bytes);
}

/// Reads [source] — a JSON file path, or `-` for stdin — and decodes it.
///
/// Throws a [FormatException] whose message is the one diagnostic line the
/// commands print after their `✗`.
Object? payloadFrom(String source, String Function() readStdin) {
  final String raw;
  if (source == '-') {
    raw = readStdin();
  } else {
    final file = File(source);
    if (!file.existsSync()) {
      throw FormatException('no payload at $source');
    }
    raw = file.readAsStringSync();
  }
  try {
    return jsonDecode(raw);
  } on FormatException catch (error) {
    throw FormatException('$source is not JSON: ${error.message}');
  }
}

/// Decodes a `{"locale": {"key": "value"}}` payload.
///
/// Throws a [FormatException] naming the offending locale or key, which the
/// commands print as their one diagnostic line.
Map<String, Map<String, String>> localeUpdates(Object? payload) {
  if (payload is! Map) {
    throw const FormatException('payload must be {"locale": {"key": "value"}}');
  }
  final updates = <String, Map<String, String>>{};
  for (final locale in payload.entries) {
    final keys = locale.value;
    if (keys is! Map) {
      throw FormatException('${locale.key} must map keys to strings');
    }
    final values = <String, String>{};
    for (final pair in keys.entries) {
      final value = pair.value;
      if (value is! String) {
        throw FormatException('${locale.key}.${pair.key} must be a string');
      }
      values['${pair.key}'] = value;
    }
    updates['${locale.key}'] = values;
  }
  return updates;
}
