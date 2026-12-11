import 'package:flutter_test/flutter_test.dart';

import 'mock_convention.dart';

void main() {
  group('mockConventionViolations', () {
    test('reports one message per breach, in rule order', () {
      final violations = mockConventionViolations(const <TestTreeFile>[
        (path: 'test/mocks/mocks.dart', content: 'class MockThing {}'),
        (
          path: 'test/helpers/shared_specs.dart',
          content: '@GenerateMocks([Foo])\nvoid noop() {}',
        ),
        (path: 'test/services/a_test.mocks.dart', content: 'class MockFoo {}'),
      ]);

      expect(violations, <String>[
        'test/mocks/mocks.dart: inside a mocks/ directory. Carina keeps no '
            'shared mock tree — put the spec in the test file that needs it.',
        'test/mocks/mocks.dart: a shared mocks.dart. Carina keeps no global '
            'mock list — put the spec in the test file that needs it.',
        'test/helpers/shared_specs.dart: declares a mock spec outside a '
            '*_test.dart. The spec belongs above the main() of the test that '
            'needs it.',
        'test/services/a_test.mocks.dart: generated mocks with no generator '
            'beside them. Expected test/services/a_test.dart — delete the '
            'orphan or restore its spec.',
      ]);
    });

    test('accepts a nice-mocks spec that sits in its own test file', () {
      expect(
        mockConventionViolations(const <TestTreeFile>[
          (
            path: 'test/services/client_test.dart',
            content: '@GenerateNiceMocks([MockSpec<Client>()])\nvoid main() {}',
          ),
          (
            path: 'test/services/client_test.mocks.dart',
            content: 'class MockClient {}',
          ),
          (
            path: 'test/helpers/pump_until.dart',
            content: 'void pumpUntil() {}',
          ),
        ]),
        isEmpty,
      );
    });

    test("carina's own test tree keeps the convention", () {
      expect(mockConventionViolations(readTestTree()), isEmpty);
    });
  });

  group('readTestTree', () {
    test('reads every dart file under the tree, in path order', () {
      final tree = readTestTree();
      final paths = tree.map((file) => file.path).toList();

      expect(paths, contains('test/helpers/mock_convention.dart'));
      expect(paths, contains('test/package/no_flureadium_import_test.dart'));
      expect(paths, equals(List<String>.of(paths)..sort()));
      expect(
        tree
            .firstWhere((file) => file.path.endsWith('mock_convention.dart'))
            .content,
        contains('mockConventionViolations'),
      );
    });
  });
}
