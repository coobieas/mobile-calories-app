import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';

enum BudgetStatus { ok, warning, exceeded }

/// How much of a monthly budget is spent.
class BudgetProgress {
  const new({
    required this.budget,
    required this.category,
    required this.spent,
    required this.missingRates,
  });

  /// Computes progress for [range] (a month).
  ///
  /// A category budget counts the category and its subcategories; a budget
  /// without a category counts all expenses. Transfers never count.
  factory compute({
    required BudgetRow budget,
    required Iterable<TransactionRow> transactions,
    required Map<String, CategoryRow> categories,
    required CurrencyConverter converter,
    required DateRange range,
  }) {
    final currency = Currency.of(budget.currency);
    var spent = 0;
    var missing = 0;
    for (final t in transactions) {
      if (t.deletedAt != null ||
          t.transferGroupId != null ||
          t.type != TransactionType.expense ||
          !range.contains(t.occurredAt)) {
        continue;
      }
      final categoryId = budget.categoryId;
      if (categoryId != null) {
        final c = t.categoryId == null ? null : categories[t.categoryId];
        if (c == null || (c.id != categoryId && c.parentId != categoryId)) {
          continue;
        }
      }
      final converted = converter.convert(
        Money(t.amountMinor, Currency.of(t.currency)),
        currency,
        t.occurredAt,
      );
      if (converted == null) {
        missing++;
      } else {
        spent += converted.minor;
      }
    }
    return BudgetProgress(
      budget: budget,
      category: budget.categoryId == null
          ? null
          : categories[budget.categoryId],
      spent: Money(spent, currency),
      missingRates: missing,
    );
  }

  final BudgetRow budget;

  /// `null` for the "all expenses" budget.
  final CategoryRow? category;
  final Money spent;

  /// Operations left out because their currency has no rate yet.
  final int missingRates;

  Money get limit => Money(budget.amountMinor, Currency.of(budget.currency));
  Money get remaining => limit - spent;

  /// Spent share of the limit, e.g. 0.85 for 85%.
  double get ratio => limit.minor == 0 ? 0 : spent.minor / limit.minor;

  /// Warning from 80%, exceeded from 100% (as in the MVP plan).
  BudgetStatus get status => switch (ratio) {
    >= 1 => BudgetStatus.exceeded,
    >= 0.8 => BudgetStatus.warning,
    _ => BudgetStatus.ok,
  };
}
