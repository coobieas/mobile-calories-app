import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/accounts/presentation/add_account_sheet.dart';
import 'package:finance_app/features/budgets/presentation/budgets_providers.dart';
import 'package:finance_app/features/budgets/presentation/budgets_screen.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/recurring/data/recurring_repository.dart';
import 'package:finance_app/features/recurring/presentation/recurring_screen.dart';
import 'package:finance_app/features/reports/presentation/reports_screen.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Remind about a manual backup when the last one is older than this.
const backupReminderInterval = Duration(days: 30);

class DashboardScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider).value;
    final accounts = ref.watch(accountsWithBalanceProvider).value ?? const [];
    final lastBackup = settings?.lastBackupAt;
    final needsBackup =
        accounts.isNotEmpty &&
        (lastBackup == null ||
            DateTime.now().difference(lastBackup) > backupReminderInterval);
    final budgets = ref.watch(budgetProgressProvider).value ?? const [];
    final today = DateTime.now();
    final weekAhead = DateTime(today.year, today.month, today.day + 7);
    final upcoming = [
      for (final p
          in ref.watch(upcomingRecurringProvider).value ??
              const <UpcomingPayment>[])
        if (p.next != null && !p.next!.isAfter(weekAhead)) p,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      floatingActionButton: FloatingActionButton.extended(
        // Tabs stay alive in the shell, so default hero tags would clash.
        heroTag: null,
        key: const Key('quickAdd'),
        onPressed: () => context.push(Routes.newTransaction),
        icon: const Icon(Icons.add),
        label: Text(l10n.transactionsAdd),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          const _BalanceCard(),
          if (needsBackup)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              color: theme.colorScheme.tertiaryContainer,
              child: ListTile(
                key: const Key('backupReminder'),
                leading: const Icon(Icons.backup_outlined),
                title: Text(l10n.backupReminderTitle),
                subtitle: Text(l10n.backupReminderBody),
                onTap: () => context.push(Routes.backup),
              ),
            ),
          if (budgets.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.budgets,
              onMore: () => context.push(Routes.budgets),
            ),
            for (final p in budgets.take(3)) BudgetProgressTile(progress: p),
          ],
          if (upcoming.isNotEmpty) ...[
            _SectionHeader(
              key: const Key('upcomingPayments'),
              title: l10n.dashboardUpcoming,
              onMore: () => context.push(Routes.recurring),
            ),
            for (final p in upcoming.take(3))
              RecurringRuleTile(rule: p.rule, next: p.next),
          ],
          _SectionHeader(
            title: l10n.dashboardRecent,
            onMore: () => context.go(Routes.transactions),
          ),
          AsyncValueView(
            value: ref.watch(recentTransactionsProvider),
            data: (items) => items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.transactionsEmpty),
                  )
                : Column(
                    children: [
                      for (final item in items) TransactionTile(item: item),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    final base = ref.watch(baseCurrencyProvider);
    final converter = ref.watch(currencyConverterProvider).value;
    final month = ref.watch(
      monthReportProvider(DateRange.month(DateTime.now())),
    );

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AsyncValueView(
          value: ref.watch(accountsWithBalanceProvider),
          data: (accounts) {
            if (accounts.isEmpty) {
              // First launch: pick the main currency before any amounts exist.
              return Column(
                key: const Key('welcome'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.welcomeTitle, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(l10n.welcomeBody),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: const Key('welcomeCurrency'),
                    initialValue: base.code,
                    decoration: InputDecoration(
                      labelText: l10n.settingsBaseCurrency,
                    ),
                    items: [
                      for (final c in Currency.all)
                        DropdownMenuItem(value: c.code, child: Text(c.code)),
                    ],
                    onChanged: (code) async {
                      if (code == null || code == base.code) return;
                      await ref
                          .read(settingsRepositoryProvider)
                          .setBaseCurrency(Currency.of(code));
                      await ref
                          .read(ratesServiceProvider)
                          .refreshIfDue(force: true);
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('welcomeAddAccount'),
                    onPressed: () => showAddAccountSheet(context),
                    child: Text(l10n.accountsAdd),
                  ),
                ],
              );
            }
            // Current balance uses the latest known rate.
            final now = DateTime.now();
            var total = Money.zero(base);
            final unconverted = <String, Money>{};
            for (final a in accounts) {
              final converted = converter?.convert(a.balance, base, now);
              if (converted != null) {
                total += converted;
              } else {
                unconverted.update(
                  a.currency.code,
                  (sum) => sum + a.balance,
                  ifAbsent: () => a.balance,
                );
              }
            }
            final totals = month.value?.totals;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.dashboardTotal, style: theme.textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(
                  total.format(locale: locale),
                  key: const Key('totalBalance'),
                  style: theme.textTheme.headlineMedium,
                ),
                for (final m in unconverted.values)
                  Text(
                    '+ ${m.format(locale: locale)}',
                    style: theme.textTheme.titleMedium,
                  ),
                if (unconverted.isNotEmpty)
                  Text(l10n.missingRatesHint, style: theme.textTheme.bodySmall),
                if (totals != null) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _Figure(
                          label: l10n.monthIncome,
                          value: totals.income.format(locale: locale),
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        child: _Figure(
                          label: l10n.monthExpenses,
                          value: totals.expense.format(locale: locale),
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const new({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        FittedBox(
          child: Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const new({required this.title, this.onMore, super.key});

  final String title;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (onMore != null)
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: onMore,
            ),
        ],
      ),
    );
  }
}
