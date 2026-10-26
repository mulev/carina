// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Serbian (`sr`).
class CarinaLocalizationsSr extends CarinaLocalizations {
  CarinaLocalizationsSr([String locale = 'sr']) : super(locale);

  @override
  String get acquisitionDuplicateAddAnyway => 'Додај свеједно';

  @override
  String acquisitionDuplicateOpen(String title) {
    return 'Отвори \"$title\"';
  }

  @override
  String get acquisitionDuplicateSheetBody =>
      'Ова ставка одговара ставци која је већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetBodyHighConfidence =>
      'Ова ставка је већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetBodyLowConfidence =>
      'Ова ставка је можда већ у вашој збирци.';

  @override
  String get acquisitionDuplicateSheetTitle => 'Већ је у вашој збирци';

  @override
  String get acquisitionPermissionPlatformNotSupported =>
      'Платформа није подржана';

  @override
  String get acquisitionPermissionStorageEnableInSettings =>
      'Омогућите дозволу за складиштење у подешавањима';

  @override
  String get acquisitionPermissionStorageRequired =>
      'Дозвола за складиштење је потребна за додавање ставки';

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
