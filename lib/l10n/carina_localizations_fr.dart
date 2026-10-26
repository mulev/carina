// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class CarinaLocalizationsFr extends CarinaLocalizations {
  CarinaLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Ajouter quand même';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ouvrir \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Cet élément correspond à un élément déjà présent dans votre collection.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Cet élément est déjà dans votre collection.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Cet élément est peut-être déjà dans votre collection.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Déjà dans votre collection';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Plateforme non prise en charge';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Veuillez activer l’autorisation de stockage dans les paramètres';

  @override
  String get acquisitionPermissionStorageRequired =>
      'L’autorisation de stockage est requise pour ajouter des éléments';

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
