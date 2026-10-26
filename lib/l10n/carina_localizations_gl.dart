// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Galician (`gl`).
class CarinaLocalizationsGl extends CarinaLocalizations {
  CarinaLocalizationsGl([String locale = 'gl']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo foi mal. Por favor, téntao de novo.';

  @override
  String get collectionActionEdit => 'Editar detalles';

  @override
  String get commonDownloadFailedRetry =>
      'Produciuse un erro na descarga. Toca dúas veces para tentar de novo.';

  @override
  String get commonError => 'Erro';

  @override
  String get commonGotIt => 'Entendido';

  @override
  String get commonLoading => 'Cargando...';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonUnknown => 'Descoñecido';
}
