// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class CarinaLocalizationsFr extends CarinaLocalizations {
  CarinaLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get collectionActionEdit => 'Modifier les détails';

  @override
  String get collectionFabOpenActions => 'Ouvrir les options d’ajout';

  @override
  String get collectionFilterAll => 'Tout';

  @override
  String get collectionOfflineMode => 'Mode hors ligne';

  @override
  String get collectionSearchHint => 'Rechercher';

  @override
  String get collectionSortTooltip => 'Trier';

  @override
  String get commonDownloadFailedRetry =>
      'Échec du téléchargement. Touchez deux fois pour réessayer.';

  @override
  String get commonError => 'Erreur';

  @override
  String get commonGotIt => 'Compris';

  @override
  String get commonLoading => 'Chargement...';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonUnknown => 'Inconnu';
}
