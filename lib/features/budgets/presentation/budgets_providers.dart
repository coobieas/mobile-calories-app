import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/utils/async_combine.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/features/budgets/data/budgets_repository.dart';
import 'package:finance_app/features/budgets/domain/budget_progress.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final budgetsProvider = StreamProvider<List<BudgetRow>>(
  (ref) => ref.watch(budgetsRepositoryProvider).watchAll(),
);

/// Progress of every budget in the current month.
final budgetProgressProvider = Provider<AsyncValue<List<BudgetProgress>>>((
  ref,
) {
  final month = DateRange.month(DateTime.now());
  final budgets = ref.watch(budgetsProvider);
  final rows = ref.watch(periodRowsProvider(month));
  final categories = ref.watch(allCategoriesProvider);
  final converter = ref.watch(currencyConverterProvider);
  return combineAsync([budgets, rows, categories, converter], () {
    final byId = {for (final c in categories.requireValue) c.id: c};
    return [
      for (final b in budgets.requireValue)
        BudgetProgress.compute(
          budget: b,
          transactions: rows.requireValue,
          categories: byId,
          converter: converter.requireValue,
          range: month,
        ),
    ];
  });
});
