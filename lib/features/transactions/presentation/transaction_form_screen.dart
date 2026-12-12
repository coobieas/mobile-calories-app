import 'dart:async';

import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/core/widgets/dialogs.dart';
import 'package:finance_app/features/accounts/domain/account_with_balance.dart';
import 'package:finance_app/features/accounts/presentation/accounts_providers.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

enum EntryKind { expense, income, transfer }

/// Adds a new operation, edits an existing one ([transactionId]) or starts a
/// new one as a copy of another ([copyOf]) dated now.
class TransactionFormScreen extends ConsumerStatefulWidget {
  const new({this.transactionId, this.initialKind, this.copyOf, super.key});

  final String? transactionId;
  final EntryKind? initialKind;
  final String? copyOf;

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _received = TextEditingController();
  final _note = TextEditingController();

  late EntryKind _kind = widget.initialKind ?? EntryKind.expense;
  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  DateTime _date = DateTime.now();
  bool _saving = false;
  bool _loaded = false;

  // When editing a transfer: its group id.
  String? _transferGroupId;

  bool get _isEditing => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing || widget.copyOf != null) {
      unawaited(_load());
    } else {
      _loaded = true;
    }
  }

  Future<void> _load() async {
    final repo = ref.read(transactionsRepositoryProvider);
    final row = await repo.findById(widget.transactionId ?? widget.copyOf!);
    if (!mounted) return;
    if (row == null) {
      context.pop();
      return;
    }
    final groupId = row.transferGroupId;
    if (groupId != null) {
      final legs = await repo.transferLegs(groupId);
      if (!mounted || legs.length != 2) return;
      final out = legs.first;
      final inc = legs.last;
      _transferGroupId = groupId;
      _kind = EntryKind.transfer;
      _accountId = out.accountId;
      _toAccountId = inc.accountId;
      _amount.text = _plain(out.amountMinor, out.currency);
      _received.text = _plain(inc.amountMinor, inc.currency);
      _date = out.occurredAt.toLocal();
      _note.text = out.note ?? '';
    } else {
      _kind = row.type == TransactionType.income
          ? EntryKind.income
          : EntryKind.expense;
      _accountId = row.accountId;
      _categoryId = row.categoryId;
      _amount.text = _plain(row.amountMinor, row.currency);
      _date = row.occurredAt.toLocal();
      _note.text = row.note ?? '';
    }
    if (!_isEditing) {
      // A copy is a new operation: new transfer group, dated now.
      _transferGroupId = null;
      _date = DateTime.now();
    }
    setState(() => _loaded = true);
  }

  String _plain(int minor, String currency) =>
      Money(minor, Currency.of(currency)).amount.toString();

  @override
  void dispose() {
    _amount.dispose();
    _received.dispose();
    _note.dispose();
    super.dispose();
  }

  AccountWithBalance? _find(List<AccountWithBalance> accounts, String? id) {
    for (final a in accounts) {
      if (a.account.id == id) return a;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    setState(() {
      // Keep the current time of day so same-day operations stay ordered.
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        now.hour,
        now.minute,
      );
    });
  }

  Future<void> _save(List<AccountWithBalance> accounts) async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    final from = _find(accounts, _accountId)!;
    final amount = Money.tryParse(_amount.text, from.currency)!;
    final repo = ref.read(transactionsRepositoryProvider);
    setState(() => _saving = true);
    try {
      if (_kind == EntryKind.transfer) {
        final to = _find(accounts, _toAccountId)!;
        final received = to.currency == from.currency
            ? amount
            : Money.tryParse(_received.text, to.currency)!;
        if (_transferGroupId != null) {
          await repo.updateTransfer(
            _transferGroupId!,
            fromAccountId: from.account.id,
            toAccountId: to.account.id,
            sent: amount,
            received: received,
            occurredAt: _date,
            note: _note.text,
          );
        } else {
          await repo.addTransfer(
            fromAccountId: from.account.id,
            toAccountId: to.account.id,
            sent: amount,
            received: received,
            occurredAt: _date,
            note: _note.text,
          );
        }
      } else {
        final type = _kind == EntryKind.income
            ? TransactionType.income
            : TransactionType.expense;
        if (_isEditing) {
          await repo.update(
            widget.transactionId!,
            type: type,
            accountId: from.account.id,
            amount: amount,
            occurredAt: _date,
            categoryId: _categoryId,
            note: _note.text,
          );
        } else {
          await repo.add(
            type: type,
            accountId: from.account.id,
            amount: amount,
            occurredAt: _date,
            categoryId: _categoryId,
            note: _note.text,
          );
        }
      }
      if (mounted) context.pop();
      // Repositories reject invalid input (e.g. a deleted account) this way.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      if (mounted) showMessage(context, l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmAction(context, title: l10n.deleteTransaction);
    if (!ok || !mounted) return;
    await ref
        .read(transactionsRepositoryProvider)
        .delete(widget.transactionId!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(accountsWithBalanceProvider).value;
    final archived = ref.watch(archivedAccountsProvider).value ?? const [];
    // An archived account stays selectable for operations already on it, so
    // editing one never moves it to another account.
    final accounts = active == null
        ? null
        : [
            ...active,
            for (final a in archived)
              if (a.account.id == _accountId || a.account.id == _toAccountId) a,
          ];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    // The operation's account was deleted: saving would move the operation
    // to another account, so it can only be deleted.
    final accountGone =
        _isEditing &&
        _loaded &&
        accounts != null &&
        (_find(accounts, _accountId) == null ||
            (_kind == EntryKind.transfer &&
                _find(accounts, _toAccountId) == null));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.editTransaction : l10n.transactionsAdd),
        actions: [
          // Always reachable, even with the keyboard open.
          if (_isEditing && _loaded && !accountGone)
            IconButton(
              key: const Key('copyTransaction'),
              tooltip: l10n.repeatTransaction,
              icon: const Icon(Icons.copy_outlined),
              onPressed: () => context.pushReplacement(
                Routes.copyTransaction(widget.transactionId!),
              ),
            ),
          if (accounts != null &&
              accounts.isNotEmpty &&
              _loaded &&
              !accountGone)
            IconButton(
              key: const Key('saveTransaction'),
              tooltip: l10n.save,
              icon: const Icon(Icons.check),
              onPressed: _saving ? null : () => _save(accounts),
            ),
          if (_isEditing)
            IconButton(
              key: const Key('deleteTransaction'),
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
              onPressed: _delete,
            ),
        ],
      ),
      body: (!_loaded || accounts == null)
          ? const Center(child: CircularProgressIndicator())
          : accountGone
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.accountDeletedOperation,
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : accounts.isEmpty
          ? Center(child: Text(l10n.needAccountFirst))
          : _buildForm(context, l10n, accounts, categories),
    );
  }

  Widget _buildForm(
    BuildContext context,
    AppLocalizations l10n,
    List<AccountWithBalance> accounts,
    List<CategoryRow> categories,
  ) {
    _accountId ??= accounts.first.account.id;
    if (_find(accounts, _accountId) == null) {
      _accountId = accounts.first.account.id;
    }
    final from = _find(accounts, _accountId)!;
    final to = _find(accounts, _toAccountId);
    final crossCurrency = to != null && to.currency != from.currency;
    final kind = _kind == EntryKind.income
        ? CategoryKind.income
        : CategoryKind.expense;
    final visibleCategories = [
      for (final c in categories)
        if (c.kind == kind) c,
    ];
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<EntryKind>(
            segments: [
              ButtonSegment(
                value: EntryKind.expense,
                label: Text(l10n.expense),
              ),
              ButtonSegment(value: EntryKind.income, label: Text(l10n.income)),
              ButtonSegment(
                value: EntryKind.transfer,
                label: Text(l10n.transfer),
              ),
            ],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: _isEditing
                // Changing between a transfer and an operation is a different
                // record shape; delete and re-create instead.
                ? (_transferGroupId == null
                      ? (s) {
                          if (s.first == EntryKind.transfer) return;
                          setState(() {
                            _kind = s.first;
                            _categoryId = null;
                          });
                        }
                      : null)
                : (s) => setState(() {
                    _kind = s.first;
                    _categoryId = null;
                  }),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('amountField'),
            controller: _amount,
            autofocus: !_isEditing,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              labelText: l10n.amount,
              suffixText: from.currency.code,
            ),
            validator: (v) {
              final m = Money.tryParse(v ?? '', from.currency);
              return (m == null || m.minor <= 0) ? l10n.invalidAmount : null;
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: const Key('accountField'),
            initialValue: _accountId,
            decoration: InputDecoration(
              labelText: _kind == EntryKind.transfer
                  ? l10n.fromAccount
                  : l10n.account,
            ),
            items: [
              for (final a in accounts)
                DropdownMenuItem(
                  value: a.account.id,
                  child: Text('${a.account.name} · ${a.currency.code}'),
                ),
            ],
            onChanged: (id) => setState(() => _accountId = id),
          ),
          if (_kind == EntryKind.transfer) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              isExpanded: true,
              key: const Key('toAccountField'),
              initialValue: _toAccountId,
              decoration: InputDecoration(labelText: l10n.toAccount),
              items: [
                for (final a in accounts)
                  if (a.account.id != _accountId)
                    DropdownMenuItem(
                      value: a.account.id,
                      child: Text('${a.account.name} · ${a.currency.code}'),
                    ),
              ],
              validator: (id) =>
                  (id == null || id == _accountId) ? l10n.requiredField : null,
              onChanged: (id) => setState(() => _toAccountId = id),
            ),
            if (crossCurrency) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('receivedField'),
                controller: _received,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.receivedAmount,
                  suffixText: to.currency.code,
                ),
                validator: (v) {
                  final m = Money.tryParse(v ?? '', to.currency);
                  return (m == null || m.minor <= 0)
                      ? l10n.invalidAmount
                      : null;
                },
              ),
            ],
          ] else ...[
            const SizedBox(height: 16),
            Text(l10n.category, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in visibleCategories)
                  ChoiceChip(
                    key: Key('category_${c.id}'),
                    avatar: Icon(
                      iconByName(c.icon),
                      size: 18,
                      color: c.color == null ? null : Color(c.color!),
                    ),
                    label: Text(
                      categoryDisplayName(
                        c,
                        Localizations.localeOf(context).languageCode,
                      ),
                    ),
                    selected: _categoryId == c.id,
                    onSelected: (selected) =>
                        setState(() => _categoryId = selected ? c.id : null),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(DateFormat.yMMMMd(locale).format(_date)),
            onTap: _pickDate,
          ),
          TextFormField(
            key: const Key('noteField'),
            controller: _note,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.note),
          ),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('saveTransactionBottom'),
            onPressed: _saving ? null : () => _save(accounts),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
