import 'dart:async';

import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/widgets/async_value_view.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/accounts/domain/account_with_balance.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/recurring/data/recurring_repository.dart';
import 'package:finance_app/features/recurring/domain/schedule.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String frequencyLabel(AppLocalizations l10n, RecurrenceFrequency f) =>
    switch (f) {
      RecurrenceFrequency.day => l10n.everyDay,
      RecurrenceFrequency.week => l10n.everyWeek,
      RecurrenceFrequency.month => l10n.everyMonth,
      RecurrenceFrequency.year => l10n.everyYear,
    };

class RecurringScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recurring)),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        key: const Key('addRecurring'),
        tooltip: l10n.recurringAdd,
        onPressed: () => showRecurringEditor(context),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView(
        value: ref.watch(upcomingRecurringProvider),
        data: (items) => items.isEmpty
            ? EmptyState(icon: Icons.event_repeat, message: l10n.recurringEmpty)
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final p in items)
                    RecurringRuleTile(rule: p.rule, next: p.next),
                ],
              ),
      ),
    );
  }
}

/// A recurring rule with its next date; opens the editor on tap.
class RecurringRuleTile extends ConsumerWidget {
  const new({required this.rule, required this.next, super.key});

  final RecurringRuleRow rule;
  final DateTime? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final colors = Theme.of(context).colorScheme;
    final categories = ref.watch(allCategoriesProvider).value ?? const [];
    final accounts = [
      ...?ref.watch(accountsWithBalanceProvider).value,
      ...?ref.watch(archivedAccountsProvider).value,
    ];
    final category = categories
        .where((c) => c.id == rule.categoryId)
        .firstOrNull;
    final account = accounts
        .where((a) => a.account.id == rule.accountId)
        .firstOrNull;
    final next = this.next;
    final income = rule.type == TransactionType.income;
    final amount = Money(
      rule.amountMinor,
      Currency.of(rule.currency),
    ).format(locale: locale.toLanguageTag());
    final title =
        rule.note ??
        (category != null
            ? categoryDisplayName(category, locale.languageCode)
            : (income ? l10n.income : l10n.expense));
    return ListTile(
      leading: Icon(
        category == null ? Icons.event_repeat : iconByName(category.icon),
        color: category?.color == null ? null : Color(category!.color!),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          frequencyLabel(l10n, rule.frequency),
          ?account?.account.name,
          if (next == null)
            l10n.recurringEnded
          else
            l10n.recurringNext(
              DateFormat.MMMd(locale.toLanguageTag()).format(next),
            ),
        ].join(' · '),
      ),
      trailing: Text(
        income ? '+$amount' : '−$amount',
        style: TextStyle(
          color: income ? colors.primary : colors.error,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () => showRecurringEditor(context, existing: rule),
    );
  }
}

Future<void> showRecurringEditor(
  BuildContext context, {
  RecurringRuleRow? existing,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _RecurringEditor(existing: existing),
    ),
  );
}

class _RecurringEditor extends ConsumerStatefulWidget {
  const new({this.existing});

  final RecurringRuleRow? existing;

  @override
  ConsumerState<_RecurringEditor> createState() => _RecurringEditorState();
}

class _RecurringEditorState extends ConsumerState<_RecurringEditor> {
  final _formKey = GlobalKey<FormState>();
  late final RecurringRuleRow? _rule = widget.existing;
  late TransactionType _type = _rule?.type ?? TransactionType.expense;
  late String? _accountId = _rule?.accountId;
  late String? _categoryId = _rule?.categoryId;
  late RecurrenceFrequency _frequency =
      _rule?.frequency ?? RecurrenceFrequency.month;
  late DateTime _start = _rule?.startDate.toLocal() ?? DateTime.now();
  late final _amount = TextEditingController(
    text: _rule == null
        ? ''
        : Money(
            _rule.amountMinor,
            Currency.of(_rule.currency),
          ).amount.toString(),
  );
  late final _note = TextEditingController(text: _rule?.note);
  bool _saving = false;

  /// When the edited rule last recorded an operation.
  DateTime? _lastCreated;

  @override
  void initState() {
    super.initState();
    final rule = _rule;
    if (rule != null) {
      unawaited(
        ref.read(recurringRepositoryProvider).lastCreated(rule.id).then((d) {
          if (mounted) setState(() => _lastCreated = d);
        }),
      );
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(List<AccountWithBalance> accounts) async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final account = accounts.firstWhere((a) => a.account.id == _accountId);
    final amount = Money.tryParse(_amount.text, account.currency)!;
    final repo = ref.read(recurringRepositoryProvider);
    setState(() => _saving = true);
    try {
      final existing = _rule;
      if (existing == null) {
        await repo.create(
          type: _type,
          accountId: account.account.id,
          amount: amount,
          start: _start,
          frequency: _frequency,
          categoryId: _categoryId,
          note: _note.text,
        );
      } else {
        await repo.edit(
          existing.id,
          type: _type,
          accountId: account.account.id,
          amount: amount,
          start: _start,
          frequency: _frequency,
          categoryId: _categoryId,
          note: _note.text,
        );
      }
      final created = await repo.createDue(DateTime.now());
      if (!mounted) return;
      if (created > 0) showMessage(context, l10n.recurringCreated(created));
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmAction(
      context,
      title: l10n.recurringDelete,
      message: l10n.recurringDeleteHint,
      confirmLabel: l10n.delete,
    );
    if (!ok || !mounted) return;
    await ref.read(recurringRepositoryProvider).delete(_rule!.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _start = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(accountsWithBalanceProvider).value;
    final archived = ref.watch(archivedAccountsProvider).value ?? const [];
    final accounts = active == null
        ? null
        : [
            ...active,
            for (final a in archived)
              if (a.account.id == _accountId) a,
          ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_rule == null ? l10n.recurringAdd : l10n.recurringEdit),
        actions: [
          if (accounts != null && accounts.isNotEmpty)
            IconButton(
              key: const Key('saveRecurring'),
              tooltip: l10n.save,
              icon: const Icon(Icons.check),
              onPressed: _saving ? null : () => _save(accounts),
            ),
          if (_rule != null)
            IconButton(
              key: const Key('deleteRecurring'),
              tooltip: l10n.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: accounts == null
          ? const Center(child: CircularProgressIndicator())
          : accounts.isEmpty
          ? Center(child: Text(l10n.needAccountFirst))
          : _form(context, l10n, accounts),
    );
  }

  Widget _form(
    BuildContext context,
    AppLocalizations l10n,
    List<AccountWithBalance> accounts,
  ) {
    if (!accounts.any((a) => a.account.id == _accountId)) {
      _accountId = accounts.first.account.id;
    }
    final account = accounts.firstWhere((a) => a.account.id == _accountId);
    final locale = Localizations.localeOf(context);
    final kind = _type == TransactionType.income
        ? CategoryKind.income
        : CategoryKind.expense;
    final categories = [
      for (final c
          in ref.watch(categoriesProvider).value ?? const <CategoryRow>[])
        if (c.kind == kind) c,
    ];
    final today = DateTime.now();
    // Preview of what saving will do with the current values, so moving the
    // date of a rule that has already paid this period is visible up front.
    final schedule = Schedule(start: _start, frequency: _frequency);
    final dueNow = schedule.between(after: _lastCreated, until: today);
    final next = RecurringRepository.nextOccurrence(
      schedule,
      dueNow.isNotEmpty ? dueNow.last : _lastCreated,
    );
    final dateFormat = DateFormat.yMMMd(locale.toLanguageTag());

    return Form(
      key: _formKey,
      child: ListView(
        key: const Key('recurringForm'),
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<TransactionType>(
            segments: [
              ButtonSegment(
                value: TransactionType.expense,
                label: Text(l10n.expense),
              ),
              ButtonSegment(
                value: TransactionType.income,
                label: Text(l10n.income),
              ),
            ],
            selected: {_type},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('recurringAmount'),
            controller: _amount,
            autofocus: _rule == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: l10n.amount,
              suffixText: account.currency.code,
            ),
            validator: (v) {
              final m = Money.tryParse(v ?? '', account.currency);
              return (m == null || m.minor <= 0) ? l10n.invalidAmount : null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('recurringNote'),
            controller: _note,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.note),
          ),
          const SizedBox(height: 4),
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: _accountId,
            decoration: InputDecoration(labelText: l10n.account),
            items: [
              for (final a in accounts)
                DropdownMenuItem(
                  value: a.account.id,
                  child: Text('${a.account.name} · ${a.currency.code}'),
                ),
            ],
            onChanged: (id) => setState(() => _accountId = id),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<RecurrenceFrequency>(
            key: const Key('recurringFrequency'),
            isExpanded: true,
            initialValue: _frequency,
            decoration: InputDecoration(labelText: l10n.recurringRepeat),
            items: [
              for (final f in RecurrenceFrequency.values)
                DropdownMenuItem(
                  value: f,
                  child: Text(frequencyLabel(l10n, f)),
                ),
            ],
            onChanged: (f) => setState(() => _frequency = f ?? _frequency),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(l10n.recurringStart),
            subtitle: Text(
              DateFormat.yMMMMd(locale.toLanguageTag()).format(_start),
            ),
            onTap: _pickStart,
          ),
          Padding(
            key: const Key('recurringPreview'),
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              dueNow.isNotEmpty
                  ? l10n.recurringWillCreate(
                      dueNow.length,
                      dateFormat.format(dueNow.first),
                    )
                  : (next == null
                        ? l10n.recurringEnded
                        : l10n.recurringNext(dateFormat.format(next))),
              style: TextStyle(
                color: dueNow.isNotEmpty
                    ? Theme.of(context).colorScheme.tertiary
                    : null,
              ),
            ),
          ),
          Text(l10n.category, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in categories)
                ChoiceChip(
                  avatar: Icon(
                    iconByName(c.icon),
                    size: 18,
                    color: c.color == null ? null : Color(c.color!),
                  ),
                  label: Text(categoryDisplayName(c, locale.languageCode)),
                  selected: _categoryId == c.id,
                  onSelected: (on) =>
                      setState(() => _categoryId = on ? c.id : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
