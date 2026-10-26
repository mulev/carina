// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class CarinaLocalizationsPt extends CarinaLocalizations {
  CarinaLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo correu mal. Tenta novamente.';

  @override
  String get collectionActionEdit => 'Editar detalhes';

  @override
  String get collectionFabOpenActions => 'Abrir opções de adição';

  @override
  String get collectionFilterAll => 'Tudo';

  @override
  String get collectionOfflineMode => 'Modo offline';

  @override
  String get collectionSearchHint => 'Pesquisar';

  @override
  String get collectionSortTooltip => 'Ordenar';

  @override
  String get commonDownloadFailedRetry =>
      'Falha na transferência. Toque duas vezes para tentar novamente.';

  @override
  String get commonError => 'Erro';

  @override
  String get commonGotIt => 'Entendi';

  @override
  String get commonLoading => 'A carregar...';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonUnknown => 'Desconhecido';
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class CarinaLocalizationsPtBr extends CarinaLocalizationsPt {
  CarinaLocalizationsPtBr() : super('pt_BR');

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo deu errado. Tente novamente.';

  @override
  String get collectionActionEdit => 'Editar detalhes';

  @override
  String get collectionFabOpenActions => 'Abrir opções de adição';

  @override
  String get collectionFilterAll => 'Tudo';

  @override
  String get collectionOfflineMode => 'Modo offline';

  @override
  String get collectionSearchHint => 'Buscar';

  @override
  String get collectionSortTooltip => 'Classificar';

  @override
  String get commonDownloadFailedRetry =>
      'Falha no download. Toque duas vezes para tentar novamente.';

  @override
  String get commonError => 'Erro';

  @override
  String get commonGotIt => 'Entendi';

  @override
  String get commonLoading => 'Carregando...';

  @override
  String get commonRetry => 'Tentar novamente';

  @override
  String get commonUnknown => 'Desconhecido';
}
