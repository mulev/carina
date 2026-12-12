import 'package:carina_cli/src/l10n/language_names.dart';
import 'package:test/test.dart';

void main() {
  group('languageNames', () {
    test('holds every locale carina ships', () {
      expect(languageNames.length, 50);
    });

    test('keeps the regional codes the ARB filenames use', () {
      expect(languageNames['pt_BR'], 'Portuguese (Brazil)');
      expect(languageNames['zh_TW'], 'Chinese (Traditional)');
      expect(languageNames.containsKey('pt-BR'), isFalse);
      expect(languageNames.containsKey('zh-TW'), isFalse);
    });

    test('keeps the non-ASCII name', () {
      expect(languageNames['nb'], 'Norwegian Bokmål');
    });
  });
}
