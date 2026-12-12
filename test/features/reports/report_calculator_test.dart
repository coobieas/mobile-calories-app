import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';
import 'package:finance_app/features/reports/domain/report_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/rows.dart';
import '../rates/currency_converter_test.dart' show rate;

void main() {
  final day = DateTime(2026, 11, 10, 12);
  final month = DateRange.month(day);
  final converter = CurrencyConverter([
    rate('USD', 'UAH', '40', DateTime(2026, 11)),
  ]);
  final categories = [
    categoryRow('food'),
    categoryRow('cafe', parentId: 'food'),
    categoryRow('transport'),
  ];

  ReportCalculator calc() => ReportCalculator(
    base: Currency.uah,
    converter: converter,
    categories: categories,
  );

  test('rolls subcategories up and sorts by amount', () {
    final result = calc().expensesByCategory([
      txRow(
        type: TransactionType.expense,
        amount: 1000,
        at: day,
        categoryId: 'food',
      ),
      txRow(
        type: TransactionType.expense,
        amount: 500,
        at: day,
        categoryId: 'cafe',
      ),
      txRow(
        type: TransactionType.expense,
        amount: 2000,
        at: day,
        categoryId: 'transport',
      ),
      txRow(type: TransactionType.expense, amount: 300, at: day),
    ]);
    expect(result.map((r) => r.category?.id), ['transport', 'food', null]);
    expect(result[1].total, const Money(1500, Currency.uah));
  });

  test('converts each operation at its rate and excludes transfers', () {
    final c = calc();
    final totals = c.totals([
      txRow(type: TransactionType.income, amount: 10000, at: day),
      txRow(
        type: TransactionType.expense,
        amount: 100,
        at: day,
        currency: 'USD',
      ),
      txRow(
        type: TransactionType.expense,
        amount: 999,
        at: day,
        transferGroupId: 'g',
      ),
      txRow(
        type: TransactionType.income,
        amount: 999,
        at: day,
        transferGroupId: 'g',
      ),
      txRow(
        type: TransactionType.expense,
        amount: 777,
        at: DateTime(2026, 10, 31),
      ),
    ], month);
    expect(totals.income, const Money(10000, Currency.uah));
    expect(totals.expense, const Money(4000, Currency.uah));
    expect(totals.net, const Money(6000, Currency.uah));
    expect(c.missingRates, 0);
  });

  test('counts operations without a rate', () {
    final c = calc();
    final totals = c.totals([
      txRow(
        type: TransactionType.expense,
        amount: 100,
        at: day,
        currency: 'JPY',
      ),
    ], month);
    expect(totals.expense.isZero, isTrue);
    expect(c.missingRates, 1);
  });

  test('monthly totals cover each month in order', () {
    final months = lastMonths(day, 3);
    expect(months.first.start, DateTime(2026, 9));
    final result = calc().monthly([
      txRow(
        type: TransactionType.expense,
        amount: 100,
        at: DateTime(2026, 9, 3),
      ),
      txRow(type: TransactionType.income, amount: 500, at: day),
    ], months);
    expect(result.map((m) => m.expense.minor), [100, 0, 0]);
    expect(result.map((m) => m.income.minor), [0, 0, 500]);
  });
}
