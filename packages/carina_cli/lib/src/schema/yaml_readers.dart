import 'package:yaml/yaml.dart';

import 'carina_yaml.dart';

final _locale = RegExp(r'^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$');

/// Turns `package:yaml`'s nodes into plain Dart collections, so a caller never
/// has to know which library parsed the file.
Object? plainYaml(Object? node) => switch (node) {
  YamlMap() => {
    for (final entry in node.entries)
      entry.key.toString(): plainYaml(entry.value),
  },
  YamlList() => [for (final entry in node) plainYaml(entry)],
  _ => node,
};

/// Reads [node] as the mapping [key] of [path], or throws naming both.
Map<String, Object?> yamlMap(Object? node, String key, String path) {
  final plain = plainYaml(node);
  if (plain is! Map<String, Object?>) {
    throw CarinaSchemaError(key, 'is missing, or is not a mapping', path: path);
  }
  return plain;
}

/// Reads [value] as the optional string [key] of [path], or throws naming
/// both.
///
/// Null for an absent key, because every optional block key reads as "this
/// app declares none" rather than as an error.
String? optionalString(Object? value, String key, String path) {
  if (value == null) return null;
  if (value is! String) {
    throw CarinaSchemaError(key, 'must be a string', path: path);
  }
  return value;
}

/// Throws when [block] — the body of the [key] block of [path] — holds a key
/// outside [known], naming the offenders and the set.
///
/// What turns a typo into a message rather than a silent default: a block
/// that accepted an unknown key would read `flavour` as nothing and launch
/// without the flavor the file asked for.
void rejectUnknownKeys(
  Map<String, Object?> block,
  Set<String> known,
  String key,
  String path,
) {
  final unknown = block.keys.toSet().difference(known);
  if (unknown.isEmpty) return;
  throw CarinaSchemaError(
    key,
    'names ${unknown.join(', ')}; carina knows ${known.join(', ')}',
    path: path,
  );
}

/// Reads [key] of the `app:` mapping as a non-empty string, optionally
/// matching [pattern].
///
/// Throws [CarinaSchemaError] naming `app.<key>` and [path].
String appString(
  Map<String, Object?> app,
  String key,
  String path, [
  RegExp? pattern,
]) {
  final value = app[key];
  if (value is! String || value.isEmpty) {
    throw CarinaSchemaError(
      'app.$key',
      'must be a non-empty string',
      path: path,
    );
  }
  if (pattern != null && !pattern.hasMatch(value)) {
    throw CarinaSchemaError(
      'app.$key',
      'does not match ${pattern.pattern}: $value',
      path: path,
    );
  }
  return value;
}

/// Reads `app.display_names` as BCP-47 tag to launcher name, empty when the
/// key is absent.
Map<String, String> displayNames(Map<String, Object?> app, String path) {
  final raw = plainYaml(app['display_names']) ?? const <String, Object?>{};
  if (raw is! Map<String, Object?>) {
    throw CarinaSchemaError(
      'app.display_names',
      'must be a mapping of BCP-47 tag to name',
      path: path,
    );
  }
  final names = <String, String>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (!_locale.hasMatch(entry.key) || value is! String) {
      throw CarinaSchemaError(
        'app.display_names',
        'holds ${entry.key}, which is not a BCP-47 tag with a name',
        path: path,
      );
    }
    names[entry.key] = value;
  }
  return names;
}

/// Reads `app.previous_names`, rejecting an empty entry and one equal to the
/// current [name].
List<String> previousNames(Map<String, Object?> app, String path, String name) {
  final raw = plainYaml(app['previous_names']) ?? const <Object?>[];
  if (raw is! List) {
    throw CarinaSchemaError(
      'app.previous_names',
      'must be a list of names this app has shipped under',
      path: path,
    );
  }
  for (final entry in raw) {
    if (entry is! String || entry.isEmpty || entry == name) {
      throw CarinaSchemaError(
        'app.previous_names',
        'holds "$entry", which is empty or is the current name',
        path: path,
      );
    }
  }
  return raw.cast<String>();
}

/// Reads [key] of [doc] as a list whose every entry is in [known].
///
/// Throws [CarinaSchemaError] naming the unknown entries and the known set,
/// which is what turns a typo into a message rather than a silent no-op.
Set<String> declaredList(
  Map<String, Object?> doc,
  String key,
  Set<String> known,
  String path,
) {
  final raw = plainYaml(doc[key]);
  if (raw is! List) {
    throw CarinaSchemaError(key, 'must be a list', path: path);
  }
  final declared = {for (final entry in raw) entry.toString()};
  final unknown = declared.difference(known);
  if (unknown.isNotEmpty) {
    throw CarinaSchemaError(
      key,
      'names ${unknown.join(', ')}; carina knows ${known.join(', ')}',
      path: path,
    );
  }
  return declared;
}

/// Reads the `subsystems:` mapping of [doc] and returns the facets set to
/// `true`.
///
/// Named for what it returns rather than the key, because a bare
/// `subsystems` is unreachable from inside `CarinaYaml`: the class declares
/// a field of that name, which shadows this library's scope even in the
/// static context of `CarinaYaml.parse`.
Set<String> declaredSubsystems(Map<String, Object?> doc, String path) {
  final declared = yamlMap(doc['subsystems'], 'subsystems', path);
  final unknown = declared.keys.toSet().difference(CarinaYaml.knownSubsystems);
  if (unknown.isNotEmpty) {
    throw CarinaSchemaError(
      'subsystems',
      'names ${unknown.join(', ')}; carina ships '
          '${CarinaYaml.knownSubsystems.join(', ')}',
      path: path,
    );
  }
  return {
    for (final entry in declared.entries)
      if (entry.value == true) entry.key,
  };
}
