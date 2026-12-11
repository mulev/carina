import 'package:carina_cli/src/sync/podfile_configurations.dart';
import 'package:test/test.dart';

/// The map Flutter's own Podfile template ships.
const _created = '''
# CocoaPods analytics sends network stats synchronously affecting flutter build latency.
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
end
''';

void main() {
  test('every flavored configuration is mapped to a build type', () {
    final rewritten = mapFlavorConfigurations(_created)!;

    expect(rewritten, contains("'Debug-prod' => :debug,"));
    expect(rewritten, contains("'Profile-prod' => :release,"));
    expect(rewritten, contains("'Release-prod' => :release,"));
    expect(rewritten, contains("'Debug-fixtures' => :debug,"));
    expect(rewritten, contains("'Profile-fixtures' => :release,"));
    expect(rewritten, contains("'Release-fixtures' => :release,"));
  });

  test('the three plain entries stay', () {
    final rewritten = mapFlavorConfigurations(_created)!;

    expect(rewritten, contains("'Debug' => :debug,"));
    expect(rewritten, contains("'Profile' => :release,"));
    expect(rewritten, contains("'Release' => :release,"));
    expect(rewritten, contains('def flutter_root'));
  });

  test('a Podfile that already maps them is left alone', () {
    expect(mapFlavorConfigurations(mapFlavorConfigurations(_created)!), isNull);
  });

  test('a Podfile with no project map is left alone', () {
    expect(mapFlavorConfigurations("target 'Runner' do\nend\n"), isNull);
  });
}
