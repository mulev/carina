// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CarinaLocalizationsEn extends CarinaLocalizations {
  CarinaLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Something went wrong. Please try again.';

  @override
  String get collectionActionEdit => 'Edit Details';

  @override
  String get commonDownloadFailedRetry =>
      'Download failed. Double tap to retry.';

  @override
  String get commonError => 'Error';

  @override
  String get commonGotIt => 'Got it';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonUnknown => 'Unknown';
}
