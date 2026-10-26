// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Albanian (`sq`).
class CarinaLocalizationsSq extends CarinaLocalizations {
  CarinaLocalizationsSq([String locale = 'sq']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Diçka shkoi keq. Ju lutem provoni përsëri.';

  @override
  String get collectionActionEdit => 'Ndrysho detajet';

  @override
  String get collectionFabOpenActions => 'Hap opsionet e shtimit';

  @override
  String get collectionFilterAll => 'Të gjitha';

  @override
  String get collectionOfflineMode => 'Jashtë linje';

  @override
  String get collectionSearchHint => 'Kërko';

  @override
  String get collectionSortTooltip => 'Rendit';

  @override
  String get commonDownloadFailedRetry =>
      'Shkarkimi dështoi. Trokitni dy herë për të riprovuar.';

  @override
  String get commonError => 'Gabim';

  @override
  String get commonGotIt => 'E kuptova';

  @override
  String get commonLoading => 'Po ngarkohet...';

  @override
  String get commonRetry => 'Provo përsëri';

  @override
  String get commonUnknown => 'I panjohur';
}
