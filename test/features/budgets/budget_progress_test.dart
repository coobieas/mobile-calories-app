import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/budgets/domain/budget_progress.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/rows.dart';
import '../rates/currency_converter_test.dart' show rate;

void main() {
  final day = DateTime(2026, 11, 10);
  final month = DateRange.month(day);
  final categories = {
    for (final c in [
      categoryRow('food'),
      categoryRow('cafe', parentId: 'food'),
      categoryRow('fun'),
    ])
      c.id: c,
  };
  final converter = CurrencyConverter([rate('USD', 'UAH', '40', day)]);

  BudgetRow budget(int limit, {String? categoryId}) => BudgetRow(
    id: 'b',
    userId: localUserId,
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
    categoryId: categoryId,
    amountMinor: limit,
    currency: 'UAH',
    period: BudgetPeriod.month,
    startDate: month.startUtc,
  );

  final rows = [
    txRow(
      type: TransactionType.expense,
      amount: 5000,
      at: day,
      categoryId: 'food',
    ),
    txRow(
      type: TransactionType.expense,
      amount: 100,
      at: day,
      categoryId: 'cafe',
      currency: 'USD',
    ),
    txRow(
      type: TransactionType.expense,
      amount: 1000,
      at: day,
      categoryId: 'fun',
    ),
    txRow(
      type: TransactionType.income,
      amount: 9999,
      at: day,
      categoryId: 'food',
    ),
    txRow(
      type: TransactionType.expense,
      amount: 9999,
      at: day,
      transferGroupId: 'g',
    ),
    txRow(
      type: TransactionType.expense,
      amount: 9999,
      at: DateTime(2026, 10, 2),
      categoryId: 'food',
    ),
  ];

  BudgetProgress progress(BudgetRow b) => BudgetProgress.compute(
    budget: b,
    transactions: rows,
    categories: categories,
    converter: converter,
    range: month,
  );

  test('category budget counts subcategories, converted', () {
    final p = progress(budget(10000, categoryId: 'food'));
    expect(p.spent.minor, 9000); // 5000 + 100 USD * 40
    expect(p.status, BudgetStatus.warning);
    expect(p.remaining.minor, 1000);
  });

  test('all-expenses budget ignores income and transfers', () {
    final p = progress(budget(10000));
    expect(p.spent.minor, 10000);
    expect(p.status, BudgetStatus.exceeded);
  });

  test('status thresholds at 80% and 100%', () {
    expect(progress(budget(100000, categoryId: 'fun')).status, BudgetStatus.ok);
    expect(
      progress(budget(1250, categoryId: 'fun')).status,
      BudgetStatus.warning,
    );
    expect(
      progress(budget(999, categoryId: 'fun')).status,
      BudgetStatus.exceeded,
    );
  });
}
