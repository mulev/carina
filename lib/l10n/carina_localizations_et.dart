// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Estonian (`et`).
class CarinaLocalizationsEt extends CarinaLocalizations {
  CarinaLocalizationsEt([String locale = 'et']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Lisa ikkagi';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Ava \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'See üksus kattub juba kogus oleva üksusega.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'See üksus on juba sinu kogus.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'See üksus on võib-olla juba sinu kogus.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Juba sinu kogus';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Platvorm ei ole toetatud';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Luba salvestusluba seadetes';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Üksuste lisamiseks on vaja salvestusruumi luba';

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Midagi läks valesti. Palun proovige uuesti.';

  @override
  String get collectionActionEdit => 'Muuda üksikasju';

  @override
  String get collectionFabOpenActions => 'Ava lisamise valikud';

  @override
  String get collectionFilterAll => 'Kõik';

  @override
  String get collectionOfflineMode => 'Võrguühenduseta';

  @override
  String get collectionSearchHint => 'Otsi';

  @override
  String get collectionSortTooltip => 'Sorteeri';

  @override
  String get commonDownloadFailedRetry =>
      'Allalaadimine ebaõnnestus. Uuesti proovimiseks tehke topeltpuudutus.';

  @override
  String get commonError => 'Viga';

  @override
  String get commonGotIt => 'Selge';

  @override
  String get commonLoading => 'Laadimine...';

  @override
  String get commonRetry => 'Proovi uuesti';

  @override
  String get commonUnknown => 'Tundmatu';
}
