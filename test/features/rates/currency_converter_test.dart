import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';
import 'package:flutter_test/flutter_test.dart';

ExchangeRateRow rate(
  String base,
  String quote,
  String value,
  DateTime day, {
  RateSource source = RateSource.api,
}) {
  final now = DateTime.utc(2026);
  return ExchangeRateRow(
    id: '$base$quote$day$source',
    userId: localUserId,
    createdAt: now,
    updatedAt: now,
    base: base,
    quote: quote,
    rate: value,
    date: DateTime.utc(day.year, day.month, day.day),
    source: source,
  );
}

void main() {
  final d1 = DateTime(2026, 11, 2);
  final d2 = DateTime(2026, 11, 9);

  test('same currency is 1', () {
    expect(CurrencyConverter.empty().rate('UAH', 'UAH', d1), Decimal.one);
  });

  test('direct and inverse pairs', () {
    final c = CurrencyConverter([rate('UAH', 'USD', '0.025', d1)]);
    expect(c.rate('UAH', 'USD', d1), Decimal.parse('0.025'));
    expect(c.rate('USD', 'UAH', d1), Decimal.parse('40'));
  });

  test('cross rate through a shared currency', () {
    final c = CurrencyConverter([
      rate('UAH', 'USD', '0.025', d1),
      rate('UAH', 'EUR', '0.02', d1),
    ]);
    // 1 USD = 40 UAH = 0.8 EUR
    expect(c.rate('USD', 'EUR', d1), Decimal.parse('0.8'));
  });

  test('uses the closest earlier day, or the closest later one', () {
    final c = CurrencyConverter([
      rate('USD', 'UAH', '40', d1),
      rate('USD', 'UAH', '41', d2),
    ]);
    expect(c.rate('USD', 'UAH', DateTime(2026, 11, 5)), Decimal.parse('40'));
    expect(c.rate('USD', 'UAH', DateTime(2026, 11, 20)), Decimal.parse('41'));
    expect(c.rate('USD', 'UAH', DateTime(2026)), Decimal.parse('40'));
  });

  test('manual beats downloaded on the same day, in either direction', () {
    final c = CurrencyConverter([
      rate('UAH', 'USD', '0.025', d1),
      rate('USD', 'UAH', '42', d1, source: RateSource.manual),
    ]);
    expect(c.rate('USD', 'UAH', d1), Decimal.parse('42'));
  });

  test('a manual rate today does not replace history for old dates', () {
    final c = CurrencyConverter([
      rate('UAH', 'USD', '0.025', d1),
      rate('USD', 'UAH', '42', d2, source: RateSource.manual),
    ]);
    expect(c.rate('USD', 'UAH', d1), Decimal.parse('40'));
    expect(c.rate('USD', 'UAH', d2), Decimal.parse('42'));
  });

  test('unknown pair is null', () {
    final c = CurrencyConverter([rate('UAH', 'USD', '0.025', d1)]);
    expect(c.rate('UAH', 'JPY', d1), isNull);
    expect(
      c.convert(const Money(100, Currency.uah), Currency.of('JPY'), d1),
      isNull,
    );
  });

  test('converts money with rounding', () {
    final c = CurrencyConverter([rate('USD', 'UAH', '41.5023', d1)]);
    expect(
      c.convert(const Money(1000, Currency.usd), Currency.uah, d1),
      const Money(41502, Currency.uah),
    );
  });

  test('ignores deleted and invalid rows', () {
    final deleted = rate(
      'USD',
      'UAH',
      '40',
      d1,
    ).copyWith(deletedAt: Value(DateTime.utc(2026)));
    final c = CurrencyConverter([deleted, rate('USD', 'EUR', 'abc', d1)]);
    expect(c.rate('USD', 'UAH', d1), isNull);
    expect(c.rate('USD', 'EUR', d1), isNull);
  });
}
