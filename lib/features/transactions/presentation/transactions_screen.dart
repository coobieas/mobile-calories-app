import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/core/widgets/month_switcher.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:finance_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  DateRange _month = DateRange.month(DateTime.now());

  Future<bool> _confirmDelete(TransactionDetails item) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l10n.deleteTransaction);
    if (ok) await ref.read(transactionsRepositoryProvider).delete(item.id);
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navTransactions),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: MonthSwitcher(
            month: _month,
            onChanged: (m) => setState(() => _month = m),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        // Tabs stay alive in the shell, so default hero tags would clash.
        heroTag: null,
        key: const Key('addTransaction'),
        tooltip: l10n.transactionsAdd,
        onPressed: () => context.push(Routes.newTransaction),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView(
        value: ref.watch(monthTransactionsProvider(_month)),
        data: (items) {
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              message: l10n.transactionsEmpty,
            );
          }
          // Group by local day; items are already newest first.
          final children = <Widget>[];
          DateTime? day;
          for (final item in items) {
            final d = dateOnly(item.transaction.occurredAt);
            if (d != day) {
              day = d;
              children.add(
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    DateFormat.MMMMEEEEd(locale).format(d),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
              );
            }
            children.add(
              Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: const Icon(Icons.delete_outline),
                ),
                confirmDismiss: (_) => _confirmDelete(item),
                child: TransactionTile(item: item, showDate: false),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: children,
          );
        },
      ),
    );
  }
}
