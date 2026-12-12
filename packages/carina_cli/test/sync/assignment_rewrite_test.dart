import 'package:carina_cli/src/sync/assignment_rewrite.dart';
import 'package:test/test.dart';

void main() {
  group('xcodeSetting', () {
    const line =
        '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum;\n'
        '\t\t\t\tPRODUCT_NAME = "\$(TARGET_NAME)";\n';

    test('replaces the value and keeps the tabs and the semicolon', () {
      expect(
        rewriteAssignment(
          line,
          dialect: AssignmentDialect.xcodeSetting,
          key: 'PRODUCT_BUNDLE_IDENTIFIER',
          value: 'dev.madbunnies.komiro',
        ),
        '\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro;\n'
        '\t\t\t\tPRODUCT_NAME = "\$(TARGET_NAME)";\n',
      );
    });

    test('transform receives the matched value and its result lands', () {
      expect(
        rewriteAssignment(
          line,
          dialect: AssignmentDialect.xcodeSetting,
          key: 'PRODUCT_BUNDLE_IDENTIFIER',
          value: 'ignored',
          transform: (existing) => '$existing.Extra',
        ),
        contains('PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum.Extra;'),
      );
    });
  });

  group('xcconfig', () {
    const source =
        '// The application\'s name.\n'
        'PRODUCT_NAME = Fablum\n'
        'PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum\n'
        'PRODUCT_COPYRIGHT = Copyright © 2026 com.example. All rights reserved.\n';

    test('replaces an unquoted value and leaves the comment alone', () {
      expect(
        rewriteAssignment(
          source,
          dialect: AssignmentDialect.xcconfig,
          key: 'PRODUCT_NAME',
          value: 'Komiro',
        ),
        '// The application\'s name.\n'
        'PRODUCT_NAME = Komiro\n'
        'PRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum\n'
        'PRODUCT_COPYRIGHT = Copyright © 2026 com.example. All rights reserved.\n',
      );
    });

    test('a key that is a prefix of another does not match the longer one', () {
      const withSuffix = 'PRODUCT_NAME_SUFFIX = Beta\n';

      expect(
        rewriteAssignment(
          withSuffix,
          dialect: AssignmentDialect.xcconfig,
          key: 'PRODUCT_NAME',
          value: 'Komiro',
        ),
        isNull,
      );
    });
  });

  group('kotlinDsl', () {
    const source =
        '    namespace = "dev.madbunnies.fablum"\n'
        '        applicationId = "dev.madbunnies.fablum"\n'
        '        manifestPlaceholders["applicationName"] = '
        '"dev.madbunnies.fablum.FablumCarApplication"\n';

    test('replaces the quoted value at either indentation', () {
      final applicationId = rewriteAssignment(
        source,
        dialect: AssignmentDialect.kotlinDsl,
        key: 'applicationId',
        value: 'dev.madbunnies.komiro',
      );

      expect(
        applicationId,
        contains('        applicationId = "dev.madbunnies.komiro"'),
      );
      expect(
        applicationId,
        contains('"dev.madbunnies.fablum.FablumCarApplication"'),
      );
      expect(
        rewriteAssignment(
          source,
          dialect: AssignmentDialect.kotlinDsl,
          key: 'namespace',
          value: 'dev.madbunnies.komiro',
        ),
        contains('    namespace = "dev.madbunnies.komiro"'),
      );
    });
  });

  group('cmakeSet', () {
    const source =
        'set(BINARY_NAME "fablum")\n'
        'set(APPLICATION_ID "dev.madbunnies.fablum")\n';

    test('replaces the quoted value inside set()', () {
      expect(
        rewriteAssignment(
          source,
          dialect: AssignmentDialect.cmakeSet,
          key: 'APPLICATION_ID',
          value: 'dev.madbunnies.komiro',
        ),
        'set(BINARY_NAME "fablum")\n'
        'set(APPLICATION_ID "dev.madbunnies.komiro")\n',
      );
    });
  });

  group('cmakeProject', () {
    test('replaces the project name and keeps LANGUAGES', () {
      expect(
        rewriteAssignment(
          'cmake_minimum_required(VERSION 3.14)\n'
          'project(fablum LANGUAGES CXX)\n',
          dialect: AssignmentDialect.cmakeProject,
          key: 'project',
          value: 'komiro',
        ),
        'cmake_minimum_required(VERSION 3.14)\n'
        'project(komiro LANGUAGES CXX)\n',
      );
    });
  });

  group('winResourceValue', () {
    const source =
        '            VALUE "CompanyName", "com.example" "\\0"\n'
        '            VALUE "ProductName", "Fablum" "\\0"\n';

    test('replaces one VALUE and keeps the trailing null literal', () {
      expect(
        rewriteAssignment(
          source,
          dialect: AssignmentDialect.winResourceValue,
          key: 'ProductName',
          value: 'Komiro',
        ),
        '            VALUE "CompanyName", "com.example" "\\0"\n'
        '            VALUE "ProductName", "Komiro" "\\0"\n',
      );
    });
  });

  group('quotedArgument', () {
    test('replaces a wide string argument in C++', () {
      expect(
        rewriteAssignment(
          '  if (!window.Create(L"Fablum", origin, size)) {\n',
          dialect: AssignmentDialect.quotedArgument,
          key: 'window.Create(',
          value: 'Komiro',
        ),
        '  if (!window.Create(L"Komiro", origin, size)) {\n',
      );
    });

    test('replaces a GTK title argument', () {
      expect(
        rewriteAssignment(
          '    gtk_header_bar_set_title(header_bar, "epist");\n'
          '    gtk_window_set_title(window, "epist");\n',
          dialect: AssignmentDialect.quotedArgument,
          key: 'gtk_window_set_title(window, ',
          value: 'Komiro',
        ),
        '    gtk_header_bar_set_title(header_bar, "epist");\n'
        '    gtk_window_set_title(window, "Komiro");\n',
      );
    });

    test('replaces an XML attribute value', () {
      expect(
        rewriteAssignment(
          '    <application\n        android:label="Fablum"\n',
          dialect: AssignmentDialect.quotedArgument,
          key: 'android:label=',
          value: 'Komiro',
        ),
        '    <application\n        android:label="Komiro"\n',
      );
    });
  });

  group('every dialect', () {
    test('a value already equal to the target returns null', () {
      expect(
        rewriteAssignment(
          'set(BINARY_NAME "komiro")\n',
          dialect: AssignmentDialect.cmakeSet,
          key: 'BINARY_NAME',
          value: 'komiro',
        ),
        isNull,
      );
    });

    test('an absent key returns null rather than appending', () {
      expect(
        rewriteAssignment(
          'set(BINARY_NAME "fablum")\n',
          dialect: AssignmentDialect.cmakeSet,
          key: 'APPLICATION_ID',
          value: 'dev.madbunnies.komiro',
        ),
        isNull,
      );
    });

    test('one unchanged occurrence among changed ones still rewrites', () {
      expect(
        rewriteAssignment(
          '\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro;\n'
          '\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.fablum;\n',
          dialect: AssignmentDialect.xcodeSetting,
          key: 'PRODUCT_BUNDLE_IDENTIFIER',
          value: 'dev.madbunnies.komiro',
        ),
        '\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro;\n'
        '\t\tPRODUCT_BUNDLE_IDENTIFIER = dev.madbunnies.komiro;\n',
      );
    });
  });
}
