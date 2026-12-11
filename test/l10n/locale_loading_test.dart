import 'package:carina/l10n.dart';
import 'package:carina/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Spot-check values per locale. The two keys were chosen because they differ
// clearly across languages and carry no placeholders.
const _expected = <String, ({String retry, String loading})>{
  'ar': (retry: 'إعادة المحاولة', loading: 'جارٍ التحميل...'),
  'be': (retry: 'Паспрабаваць зноў', loading: 'Загрузка...'),
  'bg': (retry: 'Опитай отново', loading: 'Зареждане...'),
  'bs': (retry: 'Pokušaj ponovo', loading: 'Učitavanje...'),
  'ca': (retry: 'Torna-ho a intentar', loading: 'Carregant...'),
  'cs': (retry: 'Zkusit znovu', loading: 'Načítání...'),
  'cy': (retry: 'Ceisio eto', loading: 'Yn llwytho...'),
  'da': (retry: 'Prøv igen', loading: 'Indlæser...'),
  'de': (retry: 'Erneut versuchen', loading: 'Wird geladen…'),
  'el': (retry: 'Επανάληψη', loading: 'Φόρτωση...'),
  'en': (retry: 'Retry', loading: 'Loading...'),
  'es': (retry: 'Reintentar', loading: 'Cargando…'),
  'et': (retry: 'Proovi uuesti', loading: 'Laadimine...'),
  'eu': (retry: 'Saiatu berriro', loading: 'Kargatzen...'),
  'fi': (retry: 'Yritä uudelleen', loading: 'Ladataan...'),
  'fr': (retry: 'Réessayer', loading: 'Chargement...'),
  'ga': (retry: 'Athiarracht', loading: 'Ag lódáil...'),
  'gl': (retry: 'Reintentar', loading: 'Cargando...'),
  'he': (retry: 'נסה שוב', loading: 'טוען...'),
  'hi': (retry: 'पुनः प्रयास करें', loading: 'लोड हो रहा है...'),
  'hr': (retry: 'Pokušaj ponovo', loading: 'Učitavanje...'),
  'hu': (retry: 'Újrapróbálás', loading: 'Betöltés...'),
  'id': (retry: 'Coba lagi', loading: 'Memuat...'),
  'is': (retry: 'Reyna aftur', loading: 'Hleður...'),
  'it': (retry: 'Riprova', loading: 'Caricamento...'),
  'ja': (retry: '再試行', loading: '読み込み中...'),
  'ko': (retry: '다시 시도', loading: '로드 중...'),
  'lb': (retry: 'Nach eng Kéier probéieren', loading: 'Lueden...'),
  'lt': (retry: 'Bandyti dar kartą', loading: 'Kraunama...'),
  'lv': (retry: 'Mēģināt vēlreiz', loading: 'Ielādē...'),
  'mk': (retry: 'Обиди се повторно', loading: 'Вчитување...'),
  'mt': (retry: 'Erġa\' pprova', loading: 'Qed jillodja...'),
  'nb': (retry: 'Prøv igjen', loading: 'Laster...'),
  'nl': (retry: 'Opnieuw proberen', loading: 'Laden...'),
  'pl': (retry: 'Spróbuj ponownie', loading: 'Ładowanie...'),
  'pt': (retry: 'Tentar novamente', loading: 'A carregar...'),
  'pt_BR': (retry: 'Tentar novamente', loading: 'Carregando...'),
  'ro': (retry: 'Reîncearcă', loading: 'Se încarcă...'),
  'ru': (retry: 'Повторить', loading: 'Загрузка...'),
  'sk': (retry: 'Skúsiť znova', loading: 'Načítavanie...'),
  'sl': (retry: 'Poskusi znova', loading: 'Nalaganje...'),
  'sq': (retry: 'Provo përsëri', loading: 'Po ngarkohet...'),
  'sr': (retry: 'Покушај поново', loading: 'Учитавање...'),
  'sv': (retry: 'Försök igen', loading: 'Laddar...'),
  'th': (retry: 'ลองใหม่', loading: 'กำลังโหลด...'),
  'tr': (retry: 'Tekrar Dene', loading: 'Yükleniyor...'),
  'uk': (retry: 'Повторити', loading: 'Завантаження...'),
  'ur': (retry: 'دوبارہ کوشش کریں', loading: 'لوڈ ہو رہا ہے...'),
  'vi': (retry: 'Thử lại', loading: 'Đang tải...'),
  'zh': (retry: '重试', loading: '加载中...'),
  'zh_TW': (retry: '重試', loading: '載入中...'),
};

Locale _parseLocale(String code) {
  final parts = code.split('_');
  return parts.length == 2 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
}

// The two fallback delegates come first: Localizations keeps the first
// delegate that claims a type, and these only claim lb and mt, which
// flutter_localizations ships no Material strings for.
Widget _buildApp(Locale locale) => MaterialApp(
  locale: locale,
  localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
    FallbackMaterialLocalizationsDelegate(),
    FallbackCupertinoLocalizationsDelegate(),
    ...CarinaLocalizations.localizationsDelegates,
  ],
  supportedLocales: CarinaLocalizations.supportedLocales,
  home: const Scaffold(body: SizedBox.shrink()),
);

void main() {
  test('carina supports every locale in the table', () {
    expect(CarinaLocalizations.supportedLocales, hasLength(51));
    expect(_expected, hasLength(51));
  });

  group('Locale loading', () {
    for (final entry in _expected.entries) {
      final localeCode = entry.key;
      final expected = entry.value;
      final locale = _parseLocale(localeCode);

      testWidgets('$localeCode — CarinaLocalizations loads and spot-checks '
          'pass', (tester) async {
        await tester.pumpWidget(_buildApp(locale));
        await tester.pump();

        final context = tester.element(find.byType(Scaffold));
        final l10n = CarinaLocalizations.of(context);

        expect(
          l10n,
          isNotNull,
          reason:
              'CarinaLocalizations.of(context) returned null for $localeCode',
        );
        expect(
          l10n!.commonRetry,
          equals(expected.retry),
          reason: 'commonRetry mismatch for $localeCode',
        );
        expect(
          l10n.commonLoading,
          equals(expected.loading),
          reason: 'commonLoading mismatch for $localeCode',
        );
      });
    }
  });
}
