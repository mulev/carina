// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Estonian (`et`).
class CarinaLocalizationsEt extends CarinaLocalizations {
  CarinaLocalizationsEt([String locale = 'et']) : super(locale);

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
