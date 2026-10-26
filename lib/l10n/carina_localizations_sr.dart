// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class CarinaLocalizationsSr extends CarinaLocalizations {
  CarinaLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нешто је пошло наопако. Молимо покушајте поново.';

  @override
  String get collectionActionEdit => 'Уреди детаље';

  @override
  String get collectionFabOpenActions => 'Отвори опције додавања';

  @override
  String get collectionFilterAll => 'Све';

  @override
  String get collectionOfflineMode => 'Ванмрежни режим';

  @override
  String get collectionSearchHint => 'Претражи';

  @override
  String get collectionSortTooltip => 'Сортирај';

  @override
  String get commonDownloadFailedRetry =>
      'Преузимање није успело. Двапут додирните да покушате поново.';

  @override
  String get commonError => 'Грешка';

  @override
  String get commonGotIt => 'Разумем';

  @override
  String get commonLoading => 'Учитавање...';

  @override
  String get commonRetry => 'Покушај поново';

  @override
  String get commonUnknown => 'Непознато';
}
