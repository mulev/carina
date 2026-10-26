// coverage:ignore-file

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'carina_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Belarusian (`be`).
class CarinaLocalizationsBe extends CarinaLocalizations {
  CarinaLocalizationsBe([String locale = 'be']) : super(locale);

  @override
  String get bootstrapErrorSurfaceMessage =>
      'Нешта пайшло не так. Калі ласка, паўтарыце спробу.';

  @override
  String get collectionActionEdit => 'Змяніць дэталі';

  @override
  String get collectionFabOpenActions => 'Адкрыць параметры дадання';

  @override
  String get collectionFilterAll => 'Усе';

  @override
  String get collectionOfflineMode => 'Аўтаномны рэжым';

  @override
  String get collectionSearchHint => 'Пошук';

  @override
  String get collectionSortTooltip => 'Сартаванне';

  @override
  String get commonDownloadFailedRetry =>
      'Не ўдалося спампаваць. Націсніце двойчы, каб паўтарыць.';

  @override
  String get commonError => 'Памылка';

  @override
  String get commonGotIt => 'Зразумела';

  @override
  String get commonLoading => 'Загрузка...';

  @override
  String get commonRetry => 'Паспрабаваць зноў';

  @override
  String get commonUnknown => 'Невядома';
}
