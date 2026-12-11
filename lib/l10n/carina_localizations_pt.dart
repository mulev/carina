// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class CarinaLocalizationsPt extends CarinaLocalizations {
  CarinaLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Adicionar mesmo assim';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Abrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Este item corresponde a um que já existe na sua coleção.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Este item já está na tua coleção.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Este item pode já estar na tua coleção.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Já está na sua coleção';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma não suportada';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ative a permissão de armazenamento nas definições';

  @override
  String get acquisitionPermissionStorageRequired =>
      'É necessária permissão de armazenamento para adicionar itens';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo correu mal. Tenta novamente.';

  @override
  String get catalogAddSourceAction => 'Adicionar';

  @override
  String get catalogAddSourceHint => 'Endereço';

  @override
  String get catalogAddSourceTitle => 'Adicionar catálogo';

  @override
  String get catalogAddSourceUnreachable => 'Esse endereço não respondeu.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Idioma';

  @override
  String get catalogAxisSubject => 'Assunto';

  @override
  String get catalogBackToFrontPage => 'Voltar à página inicial';

  @override
  String get catalogCancelSearch => 'Cancelar pesquisa';

  @override
  String get catalogClearSearch => 'Limpar pesquisa';

  @override
  String get catalogDropKind => 'Remover o tipo';

  @override
  String get catalogDropLanguage => 'Remover o idioma';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'O $source tem $kind e tem itens em $language. Mas nada que seja as duas coisas.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Sem $kind em $language';
  }

  @override
  String get catalogErrorNetwork =>
      'Verifique a sua ligação e tente novamente.';

  @override
  String catalogFailBusy(String source) {
    return '$source está ocupado neste momento.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source já não tem $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source não abriu $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source pede uma sessão que esta aplicação ainda não consegue iniciar.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host respondeu com algo que esta aplicação não conseguiu ler.';
  }

  @override
  String get catalogFrontPage => 'a página inicial';

  @override
  String get catalogGroupEverythingElse => 'Tudo o resto';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens neste ecrã, por $axis',
      one: '$count item neste ecrã, por $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Não há nada em $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mais deste catálogo';

  @override
  String get catalogMoreInformation => 'Mais informações';

  @override
  String get catalogNothingToAcquire =>
      'Nenhum formato disponível para transferência';

  @override
  String catalogNothingToShow(String source) {
    return '$source não publicou nada para mostrar.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source publicou isto apenas em formato $format, que esta aplicação não consegue abrir.';
  }

  @override
  String get catalogOtherFormats => 'Outros formatos';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Esta aplicação filtra os itens deste ecrã. O resto do catálogo mantém-se igual.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source responde a isto por si próprio, pelo que é filtrado todo o catálogo.';
  }

  @override
  String get catalogPillAnyKind => 'Qualquer coisa';

  @override
  String get catalogPillAnyLanguage => 'Qualquer idioma';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tipo · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Idioma · $language';
  }

  @override
  String get catalogRemoveSource => 'Remover';

  @override
  String catalogResultsFor(String query) {
    return 'Resultados para «$query»';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · hoje não responde';
  }

  @override
  String get catalogSearchHint => 'Pesquisar neste catálogo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Não há nada em $source que corresponda a «$query».';
  }

  @override
  String get catalogSearchTooltip => 'Pesquisar';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source já está na sua lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total neste ecrã',
      one: '$n de $total neste ecrã',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb · $count';
  }

  @override
  String catalogStatusSourceNarrowed(
    String listKind,
    String source,
    String language,
    String wayIn,
    String crumb,
    String kind,
    String query,
  ) {
    String _temp0 = intl.Intl.selectLogic(listKind, {
      'wayIn': 'itens em $language de $source em $wayIn',
      'crumb': '$crumb · apenas em $language, segundo o catálogo',
      'search': '$source procurou «$query» nos seus $kind',
      'other':
          'Uma língua, um tipo de ficheiro: é o próprio catálogo que o diz.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · a ordem do próprio catálogo';
  }

  @override
  String get catalogSwitcherTitle => 'Catálogos';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Página principal de $source';
  }

  @override
  String get catalogTryAgain => 'Tentar novamente';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visitar $source';
  }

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
  String get commonCancel => 'Cancelar';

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

  @override
  String get guidanceNextStep => 'Seguinte';

  @override
  String get guidancePreviousStep => 'Voltar';

  @override
  String get guidanceSkip => 'Saltar';

  @override
  String get helpFaq => 'Perguntas frequentes';

  @override
  String get helpFaqNoResults => 'Nenhuma pergunta correspondente encontrada.';

  @override
  String get helpFaqSearchHint => 'Pesquisar perguntas...';

  @override
  String get helpTitle => 'Ajuda';

  @override
  String get monetizationPaywallError => 'Algo correu mal. Tenta novamente.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desbloquear';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurar compra';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Bem-vindo de volta. Está tudo desbloqueado outra vez.';

  @override
  String get monetizationPaywallStoreRetry => 'Tentar novamente';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Não foi possível carregar as opções de compra. Tente novamente.';

  @override
  String get monetizationPaywallSubscribeButton => 'Subscrever';

  @override
  String get monetizationPaywallSubtitle => 'Uma compra, tua para sempre';

  @override
  String get monetizationPaywallTitle => 'Desbloqueia tudo';

  @override
  String get monetizationRestoreNotFoundToast => 'Nenhuma compra encontrada';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurar compras';

  @override
  String get monetizationRestoreSuccessToast => 'Compra restaurada';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuito';

  @override
  String get monetizationStatusLabel => 'Estado';

  @override
  String get monetizationStatusUnlocked => 'Desbloqueado';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desbloqueia tudo com uma compra única.';

  @override
  String get monetizationUnlockNudgeCta => 'Desbloquear';

  @override
  String get monetizationUnlockNudgeDismiss => 'Agora não';

  @override
  String get monetizationUnlockNudgeTitle => 'Gostou?';

  @override
  String get viewerCloseTooltip => 'Fechar';

  @override
  String get viewerContentsTooltip => 'Índice';

  @override
  String get viewerNextSectionTooltip => 'Secção seguinte';

  @override
  String get viewerNextUnitTooltip => 'Página seguinte';

  @override
  String get viewerPreviousSectionTooltip => 'Secção anterior';

  @override
  String get viewerPreviousUnitTooltip => 'Página anterior';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Definições';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Página $current de $total';
  }
}

/// The translations for Portuguese, as used in Brazil (`pt_BR`).
class CarinaLocalizationsPtBr extends CarinaLocalizationsPt {
  CarinaLocalizationsPtBr() : super('pt_BR');

  @override
  String get acquisitionDuplicateAddAnyway => 'Adicionar mesmo assim';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Abrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Este item corresponde a um que já existe na sua coleção.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Este item já está na sua coleção.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Este item pode já estar na sua coleção.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Já está na sua coleção';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plataforma não suportada';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Ative a permissão de armazenamento nas configurações';

  @override
  String get acquisitionPermissionStorageRequired =>
      'A permissão de armazenamento é necessária para adicionar itens';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Algo deu errado. Tente novamente.';

  @override
  String get catalogAddSourceAction => 'Adicionar';

  @override
  String get catalogAddSourceHint => 'Endereço';

  @override
  String get catalogAddSourceTitle => 'Adicionar catálogo';

  @override
  String get catalogAddSourceUnreachable => 'Esse endereço não respondeu.';

  @override
  String get catalogAxisAuthor => 'Autor';

  @override
  String get catalogAxisLanguage => 'Idioma';

  @override
  String get catalogAxisSubject => 'Assunto';

  @override
  String get catalogBackToFrontPage => 'Voltar para a página inicial';

  @override
  String get catalogCancelSearch => 'Cancelar busca';

  @override
  String get catalogClearSearch => 'Limpar busca';

  @override
  String get catalogDropKind => 'Tirar o tipo';

  @override
  String get catalogDropLanguage => 'Tirar o idioma';

  @override
  String catalogEmptyBothBody(String source, String kind, String language) {
    return 'O $source tem $kind e tem itens em $language. Mas não tem nada que seja as duas coisas ao mesmo tempo.';
  }

  @override
  String catalogEmptyBothTitle(String kind, String language) {
    return 'Sem $kind em $language';
  }

  @override
  String get catalogErrorNetwork => 'Verifique sua conexão e tente novamente.';

  @override
  String catalogFailBusy(String source) {
    return '$source está ocupado agora.';
  }

  @override
  String catalogFailGone(String source, String what) {
    return '$source não tem mais $what.';
  }

  @override
  String catalogFailRefused(String source, String what) {
    return '$source não abriu $what.';
  }

  @override
  String catalogFailSignIn(String source) {
    return '$source pede um login que este aplicativo ainda não consegue fazer.';
  }

  @override
  String catalogFailUnreadable(String host) {
    return '$host respondeu com algo que este aplicativo não conseguiu ler.';
  }

  @override
  String get catalogFrontPage => 'a página inicial';

  @override
  String get catalogGroupEverythingElse => 'Todo o restante';

  @override
  String catalogGroupedBy(int count, String axis) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens nesta tela, por $axis',
      one: '$count item nesta tela, por $axis',
    );
    return '$_temp0';
  }

  @override
  String catalogLevelEmpty(String crumb) {
    return 'Não tem nada em $crumb.';
  }

  @override
  String get catalogMoreFromSource => 'Mais deste catálogo';

  @override
  String get catalogMoreInformation => 'Mais informações';

  @override
  String get catalogNothingToAcquire =>
      'Nenhum formato disponível para download';

  @override
  String catalogNothingToShow(String source) {
    return '$source não publicou nada para exibir.';
  }

  @override
  String catalogOnlyUnsupportedFormat(String source, String format) {
    return '$source publicou isto apenas no formato $format, que este aplicativo não consegue abrir.';
  }

  @override
  String get catalogOtherFormats => 'Outros formatos';

  @override
  String get catalogPickerHeaderAppAnswers =>
      'Este aplicativo filtra os itens desta tela. O resto do catálogo continua igual.';

  @override
  String catalogPickerHeaderSourceAnswers(String source) {
    return '$source responde a isso sozinho, então o catálogo inteiro é filtrado.';
  }

  @override
  String get catalogPillAnyKind => 'Qualquer coisa';

  @override
  String get catalogPillAnyLanguage => 'Qualquer idioma';

  @override
  String catalogPillKindAnswer(String kind) {
    return 'Tipo · $kind';
  }

  @override
  String catalogPillLanguageAnswer(String language) {
    return 'Idioma · $language';
  }

  @override
  String get catalogRemoveSource => 'Remover';

  @override
  String catalogResultsFor(String query) {
    return 'Resultados para “$query”';
  }

  @override
  String catalogRowNotAnswering(String host) {
    return '$host · não está respondendo hoje';
  }

  @override
  String get catalogSearchHint => 'Pesquisar neste catálogo';

  @override
  String catalogSearchNothingFound(String source, String query) {
    return 'Nada em $source corresponde a “$query”.';
  }

  @override
  String get catalogSearchTooltip => 'Buscar';

  @override
  String catalogSourceAlreadySaved(String source) {
    return '$source já está na sua lista';
  }

  @override
  String catalogStatusAppNarrowed(int n, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n de $total nesta tela',
      one: '$n de $total nesta tela',
    );
    return '$_temp0';
  }

  @override
  String catalogStatusCrumb(String crumb, String count) {
    return '$crumb · $count';
  }

  @override
  String catalogStatusSourceNarrowed(
    String listKind,
    String source,
    String language,
    String wayIn,
    String crumb,
    String kind,
    String query,
  ) {
    String _temp0 = intl.Intl.selectLogic(listKind, {
      'wayIn': 'itens em $language do $source em $wayIn',
      'crumb': '$crumb · só em $language, de acordo com o catálogo',
      'search': '$source pesquisou “$query” nos seus $kind',
      'other': 'Um idioma, um tipo de arquivo: o próprio catálogo diz isso.',
    });
    return '$_temp0';
  }

  @override
  String catalogStatusWayIn(String wayIn) {
    return '$wayIn · a ordem definida pelo catálogo';
  }

  @override
  String get catalogSwitcherTitle => 'Catálogos';

  @override
  String catalogTrailFrontPage(String source) {
    return 'Página inicial de $source';
  }

  @override
  String get catalogTryAgain => 'Tentar de novo';

  @override
  String catalogVisitWebsite(String source) {
    return 'Visitar $source';
  }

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
  String get commonCancel => 'Cancelar';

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

  @override
  String get guidanceNextStep => 'Próximo';

  @override
  String get guidancePreviousStep => 'Voltar';

  @override
  String get guidanceSkip => 'Pular';

  @override
  String get helpFaq => 'Perguntas frequentes';

  @override
  String get helpFaqNoResults => 'Nenhuma pergunta correspondente encontrada.';

  @override
  String get helpFaqSearchHint => 'Pesquisar perguntas...';

  @override
  String get helpTitle => 'Ajuda';

  @override
  String get monetizationPaywallError => 'Algo deu errado. Tente novamente.';

  @override
  String get monetizationPaywallPurchaseButton => 'Desbloquear';

  @override
  String get monetizationPaywallRestoreButton => 'Restaurar compra';

  @override
  String get monetizationPaywallRestoredOnPurchaseToast =>
      'Boas-vindas de volta. Tudo está desbloqueado de novo.';

  @override
  String get monetizationPaywallStoreRetry => 'Tentar de novo';

  @override
  String get monetizationPaywallStoreUnavailable =>
      'Não foi possível carregar as opções de compra. Tente novamente.';

  @override
  String get monetizationPaywallSubscribeButton => 'Assinar';

  @override
  String get monetizationPaywallSubtitle => 'Uma compra, sua para sempre';

  @override
  String get monetizationPaywallTitle => 'Desbloqueie tudo';

  @override
  String get monetizationRestoreNotFoundToast => 'Nenhuma compra encontrada';

  @override
  String get monetizationRestorePurchasesAction => 'Restaurar compras';

  @override
  String get monetizationRestoreSuccessToast => 'Compra restaurada';

  @override
  String get monetizationSectionTitle => 'Premium';

  @override
  String get monetizationStatusFree => 'Gratuito';

  @override
  String get monetizationStatusLabel => 'Status';

  @override
  String get monetizationStatusUnlocked => 'Desbloqueado';

  @override
  String get monetizationUnlockNudgeBody =>
      'Desbloqueie tudo com uma compra única.';

  @override
  String get monetizationUnlockNudgeCta => 'Desbloquear';

  @override
  String get monetizationUnlockNudgeDismiss => 'Agora não';

  @override
  String get monetizationUnlockNudgeTitle => 'Curtiu?';

  @override
  String get viewerCloseTooltip => 'Fechar';

  @override
  String get viewerContentsTooltip => 'Sumário';

  @override
  String get viewerNextSectionTooltip => 'Próxima seção';

  @override
  String get viewerNextUnitTooltip => 'Próxima página';

  @override
  String get viewerPreviousSectionTooltip => 'Seção anterior';

  @override
  String get viewerPreviousUnitTooltip => 'Página anterior';

  @override
  String viewerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get viewerSettingsTooltip => 'Configurações';

  @override
  String viewerUnitOfUnits(int current, int total) {
    return 'Página $current de $total';
  }
}
