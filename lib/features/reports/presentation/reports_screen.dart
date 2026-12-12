import 'dart:math' as math;

import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/async_combine.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/month_switcher.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/reports/domain/report_calculator.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class MonthReport {
  const new({
    required this.totals,
    required this.byCategory,
    required this.monthly,
    required this.missingRates,
  });

  final PeriodTotals totals;
  final List<CategoryTotal> byCategory;
  final List<PeriodTotals> monthly;
  final int missingRates;
}

/// Report for one month plus the five months before it.
final monthReportProvider = Provider.family<AsyncValue<MonthReport>, DateRange>(
  (ref, month) {
    final months = lastMonths(month.start, 6);
    final span = DateRange(months.first.start, months.last.end);
    final rows = ref.watch(periodRowsProvider(span));
    final categories = ref.watch(allCategoriesProvider);
    final converter = ref.watch(currencyConverterProvider);
    final base = ref.watch(baseCurrencyProvider);
    return combineAsync([rows, categories, converter], () {
      ReportCalculator calculator() => ReportCalculator(
        base: base,
        converter: converter.requireValue,
        categories: categories.requireValue,
      );
      final all = rows.requireValue;
      final inMonth = all.where((r) => month.contains(r.occurredAt)).toList();
      final totalsCalc = calculator();
      return MonthReport(
        totals: totalsCalc.totals(inMonth, month),
        byCategory: calculator().expensesByCategory(inMonth),
        monthly: calculator().monthly(all, months),
        missingRates: totalsCalc.missingRates,
      );
    });
  },
);

class ReportsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  DateRange _month = DateRange.month(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navReports),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: MonthSwitcher(
            month: _month,
            onChanged: (m) => setState(() => _month = m),
          ),
        ),
      ),
      body: AsyncValueView(
        value: ref.watch(monthReportProvider(_month)),
        data: (report) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _TotalsCard(totals: report.totals),
            if (report.missingRates > 0) ...[
              const SizedBox(height: 8),
              Text(
                l10n.missingRatesHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.expensesByCategory,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (report.byCategory.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(l10n.noExpenses, textAlign: TextAlign.center),
              )
            else
              _CategoryPie(items: report.byCategory, month: _month),
            const SizedBox(height: 24),
            Text(
              l10n.incomeVsExpenses,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            _MonthlyBars(months: report.monthly),
          ],
        ),
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const new({required this.totals});

  final PeriodTotals totals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    Widget cell(String label, Money value, Color? color) => Expanded(
      child: Padding(
        // Keeps a gap between neighbours when large amounts are scaled down.
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value.format(locale: locale),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(
          children: [
            cell(l10n.income, totals.income, colors.primary),
            cell(l10n.expense, totals.expense, colors.error),
            cell(l10n.net, totals.net, null),
          ],
        ),
      ),
    );
  }
}

class _CategoryPie extends StatelessWidget {
  const new({required this.items, required this.month});

  final DateRange month;

  final List<CategoryTotal> items;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final total = items.fold<int>(0, (sum, i) => sum + i.total.minor);
    Color colorOf(int index) {
      final c = items[index].category?.color;
      return Color(c ?? categoryColors[index % categoryColors.length]);
    }

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 48,
              sectionsSpace: 2,
              sections: [
                for (var i = 0; i < items.length; i++)
                  PieChartSectionData(
                    value: items[i].total.minor.toDouble(),
                    color: colorOf(i),
                    radius: 48,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < items.length; i++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              iconByName(items[i].category?.icon),
              color: colorOf(i),
            ),
            title: Text(
              items[i].category == null
                  ? l10n.uncategorized
                  : categoryDisplayName(
                      items[i].category!,
                      Localizations.localeOf(context).languageCode,
                    ),
            ),
            subtitle: Text(
              NumberFormat.percentPattern(locale)
                  .format(total == 0 ? 0 : items[i].total.minor / total),
            ),
            trailing: Text(items[i].total.format(locale: locale)),
            // Opens the month's operations of this category.
            onTap: items[i].category == null
                ? null
                : () => context.push(
                    Routes.filteredTransactions(
                      title: categoryDisplayName(
                        items[i].category!,
                        Localizations.localeOf(context).languageCode,
                      ),
                      month: month.start,
                      categoryId: items[i].category!.id,
                    ),
                  ),
          ),
      ],
    );
  }
}

class _MonthlyBars extends StatelessWidget {
  const new({required this.months});

  final List<PeriodTotals> months;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    final decimals = months.first.income.currency.decimals;
    double major(Money m) => m.minor / math.pow(10, decimals);
    final maxValue = months.fold<double>(
      0,
      (m, p) => math.max(m, math.max(major(p.income), major(p.expense))),
    );
    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxValue == 0 ? 1 : maxValue * 1.15,
          gridData: const FlGridData(drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    NumberFormat.compact(locale: locale).format(value),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= months.length) return const SizedBox();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      DateFormat.LLL(locale).format(months[i].range.start),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < months.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(
                    toY: major(months[i].income),
                    color: colors.primary,
                    width: 10,
                  ),
                  BarChartRodData(
                    toY: major(months[i].expense),
                    color: colors.error,
                    width: 10,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
