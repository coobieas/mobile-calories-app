import 'package:decimal/decimal.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Currency', () {
    test('knows ISO 4217 minor units', () {
      expect(Currency.of('uah').decimals, 2);
      expect(Currency.of('JPY').decimals, 0);
      expect(Currency.of('KWD').decimals, 3);
    });

    test('rejects unknown codes instead of guessing decimals', () {
      expect(() => Currency.of('XXX'), throwsArgumentError);
      expect(Currency.isSupported('XXX'), isFalse);
    });
  });

  group('Money.tryParse', () {
    test('accepts dot, comma and grouping spaces', () {
      expect(
        Money.tryParse('12.50', Currency.uah),
        const Money(1250, Currency.uah),
      );
      expect(
        Money.tryParse('12,5', Currency.uah),
        const Money(1250, Currency.uah),
      );
      expect(
        Money.tryParse('1 250,00', Currency.uah),
        const Money(125000, Currency.uah),
      );
      expect(
        Money.tryParse('1 250', Currency.uah),
        const Money(125000, Currency.uah),
      );
      expect(
        Money.tryParse('-3', Currency.usd),
        const Money(-300, Currency.usd),
      );
    });

    test('rejects garbage and too many decimals', () {
      expect(Money.tryParse('', Currency.uah), isNull);
      expect(Money.tryParse('abc', Currency.uah), isNull);
      expect(Money.tryParse('1.2.3', Currency.uah), isNull);
      expect(Money.tryParse('1e5', Currency.uah), isNull);
      expect(Money.tryParse('0.001', Currency.uah), isNull);
      expect(Money.tryParse('10.5', Currency.of('JPY')), isNull);
      expect(Money.tryParse('0.001', Currency.of('KWD')), isNotNull);
    });

    test('has no floating point drift', () {
      // 0.1 + 0.2 != 0.3 with doubles.
      final sum =
          Money.tryParse('0.1', Currency.usd)! +
          Money.tryParse('0.2', Currency.usd)!;
      expect(sum, Money.tryParse('0.3', Currency.usd));
    });
  });

  group('Money arithmetic', () {
    test('adds and subtracts in the same currency', () {
      const a = Money(1000, Currency.uah);
      const b = Money(250, Currency.uah);
      expect(a + b, const Money(1250, Currency.uah));
      expect(a - b, const Money(750, Currency.uah));
      expect(-a, const Money(-1000, Currency.uah));
      expect(a.compareTo(b), greaterThan(0));
    });

    test('refuses to mix currencies', () {
      expect(
        () => const Money(1, Currency.uah) + const Money(1, Currency.usd),
        throwsArgumentError,
      );
    });

    test('exposes the exact decimal amount', () {
      expect(const Money(1250, Currency.uah).amount, Decimal.parse('12.5'));
      expect(Money(1250, Currency.of('JPY')).amount, Decimal.parse('1250'));
      expect(Money(1250, Currency.of('KWD')).amount, Decimal.parse('1.25'));
    });
  });

  group('Money.convert', () {
    test('converts with a decimal rate', () {
      final uah = const Money(
        10000,
        Currency.usd,
      ).convert(Currency.uah, Decimal.parse('41.5023'));
      expect(uah, const Money(415023, Currency.uah));
    });

    test('rounds half away from zero once, at the end', () {
      // 0.05 USD * 1.5 = 0.075 EUR -> 0.08 EUR
      final rate = Decimal.parse('1.5');
      expect(
        const Money(5, Currency.usd).convert(Currency.eur, rate),
        const Money(8, Currency.eur),
      );
      expect(
        const Money(-5, Currency.usd).convert(Currency.eur, rate),
        const Money(-8, Currency.eur),
      );
    });

    test('handles currencies with different minor units', () {
      final jpy = const Money(
        1000,
        Currency.usd,
      ).convert(Currency.of('JPY'), Decimal.parse('151.237'));
      expect(jpy, Money(1512, Currency.of('JPY')));
    });

    test('same currency is a no-op', () {
      const m = Money(123, Currency.uah);
      expect(m.convert(Currency.uah, Decimal.parse('2')), m);
    });
  });

  group('Money.format', () {
    test('uses the currency minor units', () {
      expect(
        const Money(125050, Currency.usd).format(locale: 'en'),
        'USD1,250.50',
      );
      expect(Money(1250, Currency.of('JPY')).format(locale: 'en'), 'JPY1,250');
    });

    test('uses locale separators', () {
      final text = const Money(125050, Currency.uah).format(locale: 'ru');
      expect(text, contains('250,50'));
      expect(text, contains('UAH'));
    });
  });
}
