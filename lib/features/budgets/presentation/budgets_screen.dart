import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/budgets/data/budgets_repository.dart';
import 'package:finance_app/features/budgets/domain/budget_progress.dart';
import 'package:finance_app/features/budgets/presentation/budgets_providers.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class BudgetsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.budgets)),
      floatingActionButton: FloatingActionButton(
        // Tabs stay alive in the shell, so default hero tags would clash.
        heroTag: null,
        key: const Key('addBudget'),
        tooltip: l10n.addBudget,
        onPressed: () => showBudgetEditor(context),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView(
        value: ref.watch(budgetProgressProvider),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.savings_outlined,
                message: l10n.budgetsEmpty,
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final p in items)
                    BudgetProgressTile(
                      progress: p,
                      onTap: () =>
                          showBudgetEditor(context, existing: p.budget),
                    ),
                ],
              ),
      ),
    );
  }
}

/// A budget with its progress bar; used here and on the dashboard.
class BudgetProgressTile extends StatelessWidget {
  const new({required this.progress, this.onTap, super.key});

  final BudgetProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    final category = progress.category;
    final color = switch (progress.status) {
      BudgetStatus.ok => colors.primary,
      BudgetStatus.warning => Colors.orange,
      BudgetStatus.exceeded => colors.error,
    };
    final remaining = progress.remaining;
    return ListTile(
      onTap: onTap,
      leading: Icon(
        category == null ? Icons.all_inclusive : iconByName(category.icon),
        color: category?.color == null ? null : Color(category!.color!),
      ),
      title: Text(
        category == null
            ? l10n.allExpenses
            : categoryDisplayName(
                category,
                Localizations.localeOf(context).languageCode,
              ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: progress.ratio.clamp(0, 1).toDouble(),
            color: color,
            minHeight: 6,
            // The bar's value is read as a percentage; the label names it.
            semanticsLabel: l10n.budgetUsedPercent(
              (progress.ratio * 100).round(),
            ),
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 4),
          Text(
            '${progress.spent.format(locale: locale)} / '
            '${progress.limit.format(locale: locale)}',
          ),
          Text(
            remaining.isNegative
                ? l10n.budgetOver((-remaining).format(locale: locale))
                : l10n.budgetLeft(remaining.format(locale: locale)),
            style: TextStyle(color: color),
          ),
          if (progress.missingRates > 0)
            Text(
              l10n.missingRatesHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

Future<void> showBudgetEditor(BuildContext context, {BudgetRow? existing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _BudgetEditor(existing: existing),
  );
}

class _BudgetEditor extends ConsumerStatefulWidget {
  const new({this.existing});

  final BudgetRow? existing;

  @override
  ConsumerState<_BudgetEditor> createState() => _BudgetEditorState();
}

class _BudgetEditorState extends ConsumerState<_BudgetEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : Money(
            widget.existing!.amountMinor,
            Currency.of(widget.existing!.currency),
          ).amount.toString(),
  );
  late String? _categoryId = widget.existing?.categoryId;
  late final Currency _currency = widget.existing == null
      ? ref.read(baseCurrencyProvider)
      : Currency.of(widget.existing!.currency);

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final limit = Money.tryParse(_amount.text, _currency)!;
    final repo = ref.read(budgetsRepositoryProvider);
    final existing = widget.existing;
    if (existing == null) {
      await repo.create(limit: limit, categoryId: _categoryId);
    } else {
      await repo.edit(existing.id, limit: limit, categoryId: _categoryId);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l10n.deleteBudget);
    if (!ok) return;
    await ref.read(budgetsRepositoryProvider).delete(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = [
      for (final c in ref.watch(categoriesProvider).value ?? <CategoryRow>[])
        if (c.kind == CategoryKind.expense && c.parentId == null) c,
    ];
    return AlertDialog(
      title: Text(widget.existing == null ? l10n.addBudget : l10n.editBudget),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String?>(
              isExpanded: true,
              initialValue: _categoryId,
              decoration: InputDecoration(labelText: l10n.category),
              items: [
                DropdownMenuItem(child: Text(l10n.allExpenses)),
                for (final c in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(
                      categoryDisplayName(
                        c,
                        Localizations.localeOf(context).languageCode,
                      ),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('budgetAmount'),
              controller: _amount,
              autofocus: widget.existing == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.monthlyLimit,
                suffixText: _currency.code,
              ),
              validator: (v) {
                final m = Money.tryParse(v ?? '', _currency);
                return (m == null || m.minor <= 0) ? l10n.invalidAmount : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(onPressed: _delete, child: Text(l10n.delete)),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('saveBudget'),
          onPressed: _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
