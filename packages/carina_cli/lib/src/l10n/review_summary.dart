import 'dart:convert';
import 'dart:io';

import '../doctor/target_app.dart';
import 'arb_layout.dart';

/// Rolls up the review files for [only], or for every locale [layout] finds.
///
/// Reads `l10n_reviews/{locale}.json` and nothing else — no ARB file is
/// opened, so a locale with a review and no ARB is still reported.
Map<String, Object?> summarizeReviews(
  TargetApp app,
  ArbLayout layout,
  List<String>? only,
) {
  final rows = [
    for (final locale in only ?? layout.locales()) _row(app, locale),
  ];
  return {
    'reviewed': rows.where((row) => row['ship_ready'] != null).length,
    'ship_ready': rows.where((row) => row['ship_ready'] == true).length,
    'locales': rows,
  };
}

Map<String, Object?> _row(TargetApp app, String locale) {
  final file = File(app.l10nReviewFor(locale));
  if (!file.existsSync()) return {'locale': locale, 'status': 'missing'};

  final Object? data;
  try {
    data = jsonDecode(file.readAsStringSync());
  } on FormatException catch (error) {
    return {'locale': locale, 'status': 'parse_error', 'error': '$error'};
  } on FileSystemException catch (error) {
    return {'locale': locale, 'status': 'parse_error', 'error': '$error'};
  }
  if (data is! Map) {
    return {
      'locale': locale,
      'status': 'parse_error',
      'error': 'not a JSON object',
    };
  }

  final overall = switch (data['overall']) {
    final Map<dynamic, dynamic> map => map,
    _ => const <dynamic, dynamic>{},
  };
  final issues = data['issues'];
  return {
    'locale': locale,
    'ship_ready': overall['ship_ready'],
    'accuracy': overall['accuracy'],
    'nativeness': overall['nativeness'],
    'ui_fit': overall['ui_fit'],
    'weakest': overall['weakest_dimension'],
    'issueCount': issues is Map ? issues.length : 0,
    'summary': overall['summary'],
  };
}
