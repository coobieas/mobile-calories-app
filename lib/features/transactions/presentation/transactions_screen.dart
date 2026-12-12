import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/utils/dates.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/month_switcher.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:finance_app/features/transactions/domain/transaction_search.dart';
import 'package:finance_app/features/transactions/presentation/transaction_tile.dart';
import 'package:finance_app/features/transactions/presentation/transactions_providers.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const new({
    this.title,
    this.accountId,
    this.categoryId,
    this.initialMonth,
    super.key,
  });

  /// Shown instead of the tab title when the list is filtered.
  final String? title;

  /// Only operations of this account (either side of a transfer).
  final String? accountId;

  /// Only operations of this category and its subcategories.
  final String? categoryId;

  final DateTime? initialMonth;

  bool get isFiltered => accountId != null || categoryId != null;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late DateRange _month = DateRange.month(
    widget.initialMonth ?? DateTime.now(),
  );

  /// `null` while the search field is closed.
  String? _query;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _search.clear();
    setState(() => _query = null);
  }

  /// Deletes right away and offers to undo, instead of asking first.
  Future<void> _deleteWithUndo(TransactionDetails item) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(transactionsRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(item.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.transactionDeleted),
          action: SnackBarAction(
            key: const Key('undoDelete'),
            label: l10n.undo,
            onPressed: () => repo.restore(item.id),
          ),
        ),
      );
  }

  List<TransactionDetails> _applyFilter(List<TransactionDetails> items) {
    if (!widget.isFiltered) return items;
    final accountId = widget.accountId;
    final categoryId = widget.categoryId;
    final children = categoryId == null
        ? const <String>{}
        : {
            categoryId,
            for (final c
                in ref.watch(allCategoriesProvider).value ??
                    const <CategoryRow>[])
              if (c.parentId == categoryId) c.id,
          };
    return [
      for (final item in items)
        if ((accountId == null ||
                item.transaction.accountId == accountId ||
                item.counterpartAccountId == accountId) &&
            (categoryId == null || children.contains(item.category?.id)))
          item,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Scaffold(
      appBar: AppBar(
        title: _query == null
            ? Text(widget.title ?? l10n.navTransactions)
            : TextField(
                key: const Key('searchField'),
                controller: _search,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  border: InputBorder.none,
                ),
                onChanged: (q) => setState(() => _query = q),
              ),
        actions: [
          if (_query == null)
            IconButton(
              key: const Key('openSearch'),
              tooltip: l10n.searchTransactions,
              icon: const Icon(Icons.search),
              onPressed: () => setState(() => _query = ''),
            )
          else
            IconButton(
              key: const Key('closeSearch'),
              tooltip: l10n.clearSearch,
              icon: const Icon(Icons.close),
              onPressed: _closeSearch,
            ),
        ],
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
        data: (unfiltered) {
          final all = _applyFilter(unfiltered);
          final query = _query ?? '';
          final language = Localizations.localeOf(context).languageCode;
          final items = query.trim().isEmpty
              ? all
              : [
                  for (final item in all)
                    if (matchesSearch(item, query, language)) item,
                ];
          if (items.isEmpty) {
            return EmptyState(
              icon: all.isEmpty
                  ? Icons.receipt_long_outlined
                  : Icons.search_off,
              message: all.isEmpty
                  ? l10n.transactionsEmpty
                  : l10n.searchNothing,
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
                onDismissed: (_) => _deleteWithUndo(item),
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
