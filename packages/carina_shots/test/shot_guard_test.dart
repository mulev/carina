import 'package:carina_shots/carina_shots.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _show(WidgetTester tester, List<String> lines) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Column(children: [for (final line in lines) Text(line)]),
      ),
    );

void main() {
  group('noVisiblePrice', () {
    const symbolPrices = [
      r'$9.99',
      '€9,99',
      '£9.99',
      '¥990',
      '₹299',
      '₺99',
      '₽299',
      '₩9900',
      '₪39',
      '฿299',
    ];

    for (final price in symbolPrices) {
      testWidgets('fails on $price', (tester) async {
        await _show(tester, [price]);

        expect(
          () => ShotGuards.noVisiblePrice()(tester, 'S01', 'en'),
          throwsA(isA<TestFailure>()),
        );
      });
    }

    for (final price in ['19,99 zł', '249 Kč', '9,99 лв', '1 200 Ft']) {
      testWidgets('fails on the word form $price', (tester) async {
        await _show(tester, [price]);

        expect(
          () => ShotGuards.noVisiblePrice()(tester, 'S01', 'pl'),
          throwsA(isA<TestFailure>()),
        );
      });
    }

    testWidgets('fails on 1200 din under sr', (tester) async {
      await _show(tester, ['1200 din']);

      expect(
        () => ShotGuards.noVisiblePrice()(tester, 'S01', 'sr'),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('passes the same text under ro', (tester) async {
      await _show(tester, ['1200 din']);

      ShotGuards.noVisiblePrice()(tester, 'S01', 'ro');
    });

    testWidgets('still fails 19,99 lei under ro', (tester) async {
      await _show(tester, ['19,99 lei']);

      expect(
        () => ShotGuards.noVisiblePrice()(tester, 'S01', 'ro'),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('passes prose with a digit, nbsp and the ro counter', (
      tester,
    ) async {
      await _show(tester, ['4 din 5 cărți', '12\u00a0lessons', 'Chapter 3']);

      ShotGuards.noVisiblePrice()(tester, 'S01', 'ro');
    });

    testWidgets('names the shot and the offending text', (tester) async {
      await _show(tester, [r'$9.99']);

      expect(
        () => ShotGuards.noVisiblePrice()(tester, 'S07', 'en'),
        throwsA(
          isA<TestFailure>().having(
            (failure) => failure.message,
            'message',
            allOf(contains('S07'), contains(r'$9.99')),
          ),
        ),
      );
    });
  });

  group('noVisibleText', () {
    testWidgets('fails on a needle in any case', (tester) async {
      await _show(tester, ['Powered by ACME Books']);

      expect(
        () => ShotGuards.noVisibleText(['acme'])(tester, 'S01', 'en'),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('finds a needle nested deeper in the tree', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Padding(
              padding: EdgeInsets.zero,
              child: Text('internal build'),
            ),
          ),
        ),
      );

      expect(
        () => ShotGuards.noVisibleText(['internal'])(tester, 'S01', 'en'),
        throwsA(isA<TestFailure>()),
      );
    });

    testWidgets('passes when no needle appears', (tester) async {
      await _show(tester, ['A quiet shelf']);

      ShotGuards.noVisibleText(['acme', 'staging'])(tester, 'S01', 'en');
    });

    testWidgets('names the shot id in the failure', (tester) async {
      await _show(tester, ['staging build']);

      expect(
        () => ShotGuards.noVisibleText(['staging'])(tester, 'S04', 'en'),
        throwsA(
          isA<TestFailure>().having(
            (failure) => failure.message,
            'message',
            contains('S04'),
          ),
        ),
      );
    });
  });
}
