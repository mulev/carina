import 'package:carina/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child, {double widthDp = 480}) => MaterialApp(
    theme: CarinaTheme.light(),
    home: Scaffold(
      body: SizedBox(
        width: widthDp,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: CarinaSpacing.lg),
          child: child,
        ),
      ),
    ),
  );

  group('CarinaSettingSwitchRow', () {
    testWidgets('renders the label beside a switch that reports its taps', (
      tester,
    ) async {
      bool? captured;
      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: 'Pitch correction',
            subtitle: 'Keeps voices natural at higher speeds',
            value: false,
            onChanged: (v) => captured = v,
          ),
        ),
      );

      expect(find.text('Pitch correction'), findsOneWidget);
      expect(
        find.text('Keeps voices natural at higher speeds'),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(captured, isTrue);
    });

    testWidgets('a tap on the label leaves the switch alone at tablet width', (
      tester,
    ) async {
      bool? captured;
      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: 'Tap edges to turn',
            subtitle: 'Tap the left or right edge to change page',
            value: false,
            onChanged: (v) => captured = v,
          ),
          widthDp: 640,
        ),
      );

      await tester.tap(find.text('Tap edges to turn'));
      await tester.pump();
      expect(captured, isNull);

      await tester.tap(find.text('Tap the left or right edge to change page'));
      await tester.pump();
      expect(captured, isNull);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(captured, isTrue);
    });

    testWidgets('a null onChanged disables the switch and greys the title', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const CarinaSettingSwitchRow(
            title: 'Tap edges to turn',
            subtitle: 'Swipe only',
            value: true,
            onChanged: null,
          ),
        ),
      );

      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

      final context = tester.element(find.byType(CarinaSettingSwitchRow));
      final title = tester.widget<Text>(find.text('Tap edges to turn'));
      expect(title.style!.color, context.carinaColors.tertiaryLabel);
    });

    testWidgets('an enabled row draws its title in the label colour', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: 'Tap edges to turn',
            subtitle: 'Swipe only',
            value: false,
            onChanged: (_) {},
          ),
        ),
      );

      final context = tester.element(find.byType(CarinaSettingSwitchRow));
      final title = tester.widget<Text>(find.text('Tap edges to turn'));
      expect(title.style!.color, context.carinaColors.label);
    });

    testWidgets('a title too wide for the row wraps instead of overflowing', (
      tester,
    ) async {
      // 36 runes at 17pt: the Belarusian edge-tap label that overflowed 41px
      // on a 360dp phone before the label column was given a flex.
      const title = 'Дакрануцца да краю для перагортвання';

      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: title,
            subtitle: 'Толькі правядзенне пальцам',
            value: false,
            onChanged: (_) {},
          ),
          widthDp: 360,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.text(title)).height,
        greaterThan(CarinaTypography.body.fontSize! * 1.5),
      );
    });

    testWidgets('a title that fits stays on one line', (tester) async {
      // The complement of the wrapping case: this one fails if the label
      // column is narrowed enough to wrap a short title — `Expanded` swapped
      // for a fixed width, or a flex that loses to the switch.
      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: 'Tap edges to turn',
            subtitle: 'Swipe only',
            value: false,
            onChanged: (_) {},
          ),
        ),
      );

      expect(
        tester.getSize(find.text('Tap edges to turn')).height,
        lessThan(CarinaTypography.body.fontSize! * 1.5),
      );
    });

    testWidgets('the row is one semantics node carrying the title', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          CarinaSettingSwitchRow(
            title: 'Pitch correction',
            subtitle: 'Keeps voices natural at higher speeds',
            value: true,
            onChanged: (_) {},
          ),
        ),
      );

      // `isSemantics` is the partial matcher: it checks the properties named
      // here and ignores the rest. `matchesSemantics` would assert every
      // other property against its default, which this row does not promise.
      expect(
        tester.getSemantics(find.byType(Switch)),
        isSemantics(
          label: 'Pitch correction\nKeeps voices natural at higher speeds',
          isToggled: true,
        ),
      );
    });
  });
}
