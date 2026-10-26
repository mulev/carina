// Regression for the binding-init bootstrap. Lives in its own file for the
// donor's reason: `ensureInitialized()` can construct a binding and overwrite
// whatever `WidgetsBinding.instance` was, which would leak into the predicate
// cases.
//
// Carina's `test/flutter_test_config.dart` boots a `TestWidgetsFlutterBinding`
// before any test runs, so these cases assert the branch that matters in that
// situation: a binding already exists, and a second one must never be
// constructed — `BindingBase` throws on the second construction, which would
// turn a framework boot into a crash.
import 'package:carina/carina.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _AppBinding extends CarinaWidgetsBinding {}

void main() {
  test('ensureInitialized returns the live binding and is idempotent', () {
    final first = CarinaWidgetsBinding.ensureInitialized();
    final second = CarinaWidgetsBinding.ensureInitialized();

    expect(first, isA<WidgetsBinding>());
    expect(identical(first, second), isTrue);
    expect(identical(first, WidgetsBinding.instance), isTrue);
  });

  test('a live binding is never replaced, so create is not consulted', () {
    var built = 0;
    final binding = CarinaWidgetsBinding.ensureInitialized(
      create: () {
        built++;
        return _AppBinding();
      },
    );

    expect(built, 0);
    expect(identical(binding, WidgetsBinding.instance), isTrue);
  });
}
