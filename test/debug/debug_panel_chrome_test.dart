import 'package:carina/debug.dart';
import 'package:carina/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/carina_test_app.dart';

void _noop() {}

void main() {
  testWidgets('CarinaDebugButtonRow renders one button per spec, in order', (
    tester,
  ) async {
    await pumpCarinaApp(
      tester,
      child: CarinaDebugButtonRow([
        CarinaDebugButtonSpec(label: 'First', onPressed: () {}, primary: true),
        CarinaDebugButtonSpec(label: 'Second', onPressed: () {}),
        CarinaDebugButtonSpec(label: 'Third', onPressed: () {}),
      ]),
    );

    final labels = tester
        .widgetList<CarinaButton>(find.byType(CarinaButton))
        .map((button) => button.label)
        .toList();
    expect(labels, ['First', 'Second', 'Third']);
  });

  testWidgets('a primary spec renders the primary variant, false secondary', (
    tester,
  ) async {
    await pumpCarinaApp(
      tester,
      child: CarinaDebugButtonRow([
        CarinaDebugButtonSpec(label: 'Filled', onPressed: () {}, primary: true),
        CarinaDebugButtonSpec(label: 'Outlined', onPressed: () {}),
      ]),
    );

    final variants = tester
        .widgetList<CarinaButton>(find.byType(CarinaButton))
        .map((button) => button.variant)
        .toList();
    expect(variants, [
      CarinaButtonVariant.primary,
      CarinaButtonVariant.secondary,
    ]);
  });

  testWidgets('a button row button invokes its own callback', (tester) async {
    var tapped = '';
    await pumpCarinaApp(
      tester,
      child: CarinaDebugButtonRow([
        CarinaDebugButtonSpec(
          label: 'First',
          onPressed: () => tapped = 'first',
          primary: true,
        ),
        CarinaDebugButtonSpec(
          label: 'Second',
          onPressed: () => tapped = 'second',
        ),
      ]),
    );

    await tester.tap(find.text('Second'));
    await tester.pump();

    expect(tapped, 'second');
  });

  testWidgets('a spec that omits primary renders the secondary variant', (
    tester,
  ) async {
    await pumpCarinaApp(
      tester,
      child: const CarinaDebugButtonRow([
        CarinaDebugButtonSpec(label: 'Reset', onPressed: _noop),
      ]),
    );

    expect(
      tester.widget<CarinaButton>(find.byType(CarinaButton)).variant,
      CarinaButtonVariant.secondary,
    );
  });

  testWidgets('CarinaDebugSectionHeader uppercases its title', (tester) async {
    await pumpCarinaApp(
      tester,
      child: const CarinaDebugSectionHeader('Toast behaviour'),
    );

    expect(find.text('TOAST BEHAVIOUR'), findsOneWidget);
  });

  testWidgets('CarinaDebugMetricRow shows its label and its value', (
    tester,
  ) async {
    await pumpCarinaApp(
      tester,
      child: const CarinaDebugMetricRow('Cached items', '42'),
    );

    expect(find.text('Cached items'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
  });
}
