import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';

/// Spending of one top-level category (subcategories roll up into it).
class CategoryTotal {
  const new({required this.category, required this.total});

  /// `null` for operations without a category.
  final CategoryRow? category;
  final Money total;
}

class PeriodTotals {
  const new({required this.range, required this.income, required this.expense});

  final DateRange range;
  final Money income;
  final Money expense;

  Money get net => income - expense;
}

/// Aggregates operations into report figures in the main currency.
///
/// Each operation is converted at the rate of its own date. Transfers are
/// excluded: they move money between accounts and are neither income nor
/// spending. Operations whose currency has no rate are counted in
/// [missingRates] and left out of the sums.
class ReportCalculator {
  new({
    required this.base,
    required this.converter,
    required List<CategoryRow> categories,
  }) : _categories = {for (final c in categories) c.id: c};

  final Currency base;
  final CurrencyConverter converter;
  final Map<String, CategoryRow> _categories;

  int missingRates = 0;

  /// Expenses grouped by top-level category, largest first.
  List<CategoryTotal> expensesByCategory(Iterable<TransactionRow> rows) {
    final sums = <String?, int>{};
    for (final row in _relevant(rows, TransactionType.expense)) {
      final value = _toBase(row);
      if (value == null) continue;
      final key = _topLevelId(row.categoryId);
      sums[key] = (sums[key] ?? 0) + value.minor;
    }
    final result = [
      for (final e in sums.entries)
        CategoryTotal(
          category: e.key == null ? null : _categories[e.key],
          total: Money(e.value, base),
        ),
    ]..sort((a, b) => b.total.minor.compareTo(a.total.minor));
    return result;
  }

  /// Income and expenses for [range].
  PeriodTotals totals(Iterable<TransactionRow> rows, DateRange range) {
    var income = 0;
    var expense = 0;
    for (final row in rows) {
      if (row.deletedAt != null || row.transferGroupId != null) continue;
      if (!range.contains(row.occurredAt)) continue;
      final value = _toBase(row);
      if (value == null) continue;
      if (row.type == TransactionType.income) {
        income += value.minor;
      } else {
        expense += value.minor;
      }
    }
    return PeriodTotals(
      range: range,
      income: Money(income, base),
      expense: Money(expense, base),
    );
  }

  /// Totals for each month in [months], in order.
  List<PeriodTotals> monthly(
    Iterable<TransactionRow> rows,
    List<DateRange> months,
  ) {
    final list = rows.toList();
    return [for (final m in months) totals(list, m)];
  }

  /// Top-level category id for [categoryId] (itself or its parent).
  String? _topLevelId(String? categoryId) {
    if (categoryId == null) return null;
    final category = _categories[categoryId];
    if (category == null) return categoryId;
    return category.parentId ?? category.id;
  }

  Iterable<TransactionRow> _relevant(
    Iterable<TransactionRow> rows,
    TransactionType type,
  ) => rows.where(
    (r) => r.deletedAt == null && r.transferGroupId == null && r.type == type,
  );

  Money? _toBase(TransactionRow row) {
    final money = Money(row.amountMinor, Currency.of(row.currency));
    final converted = converter.convert(money, base, row.occurredAt);
    if (converted == null) missingRates++;
    return converted;
  }
}

/// The last [count] months ending with the month of [now], oldest first.
List<DateRange> lastMonths(DateTime now, int count) {
  final current = DateRange.month(now);
  return [
    for (var i = count - 1; i >= 0; i--)
      DateRange.month(DateTime(current.start.year, current.start.month - i)),
  ];
}
