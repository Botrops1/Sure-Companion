// The rules of split entries that need no screen and no database: reading and
// writing the lines, the sum check, Sure's sign, and what the form fills in by
// itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/split_lines.dart';

void main() {
  const a = SplitLine(categoryId: 'c-1', cents: 3000);
  const b = SplitLine(categoryId: 'c-2', cents: 2050);

  group('storing the lines', () {
    test('what is written is read back, with the ids of the parts', () {
      final text = SplitLines.encode([a.withServerId('tx-9'), b]);
      final back = SplitLines.decode(text)!;
      expect(back[0].serverId, 'tx-9');
      expect(back[1].serverId, isNull);
      expect(back.map((l) => l.cents), [3000, 2050]);
    });

    test('damaged or too short values mean "no split", never a crash', () {
      expect(SplitLines.decode(null), isNull);
      expect(SplitLines.decode(''), isNull);
      expect(SplitLines.decode('not json'), isNull);
      expect(SplitLines.decode('{"a":1}'), isNull);
      // One part is no split.
      expect(SplitLines.decode(SplitLines.encode([a])), isNull);
      // A part without a category, or with a zero or negative amount.
      expect(
        SplitLines.decode(
          '[{"amount_cents":5},{"category_id":"c","amount_cents":5}]',
        ),
        isNull,
      );
      expect(
        SplitLines.decode(
          '[{"category_id":"c","amount_cents":0},{"category_id":"d","amount_cents":5}]',
        ),
        isNull,
      );
      // A double is not an amount in cents.
      expect(
        SplitLines.decode(
          '[{"category_id":"c","amount_cents":1.5},{"category_id":"d","amount_cents":5}]',
        ),
        isNull,
      );
    });
  });

  group('the sum check (the owner\'s rule 8)', () {
    test('adds up exactly, with at least two parts', () {
      expect(SplitLines.addsUp([a, b], 5050), isTrue);
      expect(SplitLines.addsUp([a, b], 5051), isFalse);
      expect(SplitLines.addsUp([a, b], 5049), isFalse);
      expect(SplitLines.addsUp([a], 3000), isFalse);
      expect(SplitLines.addsUp(const [], 0), isFalse);
    });

    test('no rounding error: three thirds of an odd amount', () {
      const lines = [
        SplitLine(categoryId: 'a', cents: 3334),
        SplitLine(categoryId: 'b', cents: 3333),
        SplitLine(categoryId: 'c', cents: 3333),
      ];
      expect(SplitLines.addsUp(lines, 10000), isTrue);
    });
  });

  group('recognising a split that is already on the server', () {
    test('same parts in any order, ignoring ids', () {
      expect(SplitLines.sameParts([a, b], [b.withServerId('x'), a]), isTrue);
    });
    test('another amount, category or number of parts is not the same', () {
      expect(
        SplitLines.sameParts(
          [a, b],
          [a, const SplitLine(categoryId: 'c-2', cents: 2051)],
        ),
        isFalse,
      );
      expect(
        SplitLines.sameParts(
          [a, b],
          [a, const SplitLine(categoryId: 'c-3', cents: 2050)],
        ),
        isFalse,
      );
      expect(SplitLines.sameParts([a, b], [a]), isFalse);
    });
  });

  group('the amount Sure is sent', () {
    test('an expense is positive, an income negative', () {
      expect(SplitLines.sureAmount(a, 'EUR', income: false), '30.00');
      expect(SplitLines.sureAmount(a, 'EUR', income: true), '-30.00');
      expect(SplitLines.sureAmount(b, 'EUR', income: false), '20.50');
    });
    test('a currency without decimals has none', () {
      const yen = SplitLine(categoryId: 'c', cents: 1200);
      expect(SplitLines.sureAmount(yen, 'JPY', income: false), '1200');
    });
  });

  group('the balance under the rows', () {
    test(
      'the last row is filled in once the others have an amount (rule 9)',
      () {
        // Two rows: the first is typed, the second follows.
        expect(
          const SplitBalance(totalCents: 5050, amounts: [3000, null]).autoLast,
          2050,
        );
        // Three rows: after the second the third follows.
        expect(
          const SplitBalance(
            totalCents: 5050,
            amounts: [1000, 2000, null],
          ).autoLast,
          2050,
        );
        // Not before: the second of three is still empty.
        expect(
          const SplitBalance(
            totalCents: 5050,
            amounts: [1000, null, null],
          ).autoLast,
          isNull,
        );
      },
    );

    test(
      'nothing is filled in when nothing is left, or the total is unknown',
      () {
        expect(
          const SplitBalance(totalCents: 5050, amounts: [5050, null]).autoLast,
          isNull,
        );
        expect(
          const SplitBalance(totalCents: 5050, amounts: [6000, null]).autoLast,
          isNull,
        );
        expect(
          const SplitBalance(totalCents: null, amounts: [3000, null]).autoLast,
          isNull,
        );
      },
    );

    test('adds up only when every row is valid and the sum is exact', () {
      expect(
        const SplitBalance(totalCents: 5050, amounts: [3000, 2050]).addsUp,
        isTrue,
      );
      expect(
        const SplitBalance(totalCents: 5050, amounts: [3000, 2000]).addsUp,
        isFalse,
      );
      expect(
        const SplitBalance(totalCents: 5050, amounts: [3000, null]).addsUp,
        isFalse,
      );
      expect(
        const SplitBalance(totalCents: null, amounts: [3000, 2050]).addsUp,
        isFalse,
      );
    });

    test('left is negative when the rows hold too much', () {
      expect(
        const SplitBalance(totalCents: 5050, amounts: [3000, 2500]).left,
        -450,
      );
      expect(
        const SplitBalance(totalCents: 5050, amounts: [3000, null]).left,
        2050,
      );
      expect(
        const SplitBalance(totalCents: null, amounts: [3000, null]).left,
        isNull,
      );
    });
  });
}
