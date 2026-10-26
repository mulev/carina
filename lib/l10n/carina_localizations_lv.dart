// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Latvian (`lv`).
class CarinaLocalizationsLv extends CarinaLocalizations {
  CarinaLocalizationsLv([String locale = 'lv']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Pievienot tāpat';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Atvērt \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Šis vienums atbilst vienumam, kas jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Šis vienums jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Šis vienums, iespējams, jau ir jūsu kolekcijā.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Jau ir jūsu kolekcijā';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platforma netiek atbalstīta';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Lūdzu, iespējojiet krātuves atļauju iestatījumos';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Lai pievienotu vienumus, nepieciešama atļauja piekļuvei krātuvei';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Kaut kas nogāja greizi. Lūdzu, mēģiniet vēlreiz.';

  @override
  String get collectionActionEdit => 'Rediģēt detaļas';

  @override
  String get collectionFabOpenActions => 'Atvērt pievienošanas opcijas';

  @override
  String get collectionFilterAll => 'Visi';

  @override
  String get collectionOfflineMode => 'Bezsaistes režīms';

  @override
  String get collectionSearchHint => 'Meklēt';

  @override
  String get collectionSortTooltip => 'Kārtot';

  @override
  String get commonDownloadFailedRetry =>
      'Lejupielāde neizdevās. Divreiz pieskarieties, lai mēģinātu vēlreiz.';

  @override
  String get commonError => 'Kļūda';

  @override
  String get commonGotIt => 'Sapratu';

  @override
  String get commonLoading => 'Ielādē...';

  @override
  String get commonRetry => 'Mēģināt vēlreiz';

  @override
  String get commonUnknown => 'Nezināms';
}
