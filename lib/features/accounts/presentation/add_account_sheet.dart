import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showAddAccountSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const AddAccountSheet(),
  );
}

class AddAccountSheet extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends ConsumerState<AddAccountSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _balance = TextEditingController(text: '0');
  AccountType _type = AccountType.card;
  late Currency _currency = ref.read(baseCurrencyProvider);
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(accountsRepositoryProvider)
          .create(
            name: _name.text,
            type: _type,
            initialBalance: Money.tryParse(_balance.text, _currency)!,
            icon: _iconFor(_type),
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _iconFor(AccountType type) => switch (type) {
    AccountType.cash => 'payments',
    AccountType.card => 'credit_card',
    AccountType.bank => 'account_balance',
    AccountType.savings => 'savings',
  };

  String _typeLabel(AppLocalizations l10n, AccountType type) => switch (type) {
    AccountType.cash => l10n.accountTypeCash,
    AccountType.card => l10n.accountTypeCard,
    AccountType.bank => l10n.accountTypeBank,
    AccountType.savings => l10n.accountTypeSavings,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.accountsAdd,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('accountName'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.accountName),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final t in AccountType.values)
                  ChoiceChip(
                    label: Text(_typeLabel(l10n, t)),
                    selected: _type == t,
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const Key('accountBalance'),
                    controller: _balance,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.accountInitialBalance,
                    ),
                    validator: (v) => Money.tryParse(v ?? '', _currency) == null
                        ? l10n.invalidAmount
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownMenu<Currency>(
                  initialSelection: _currency,
                  label: Text(l10n.accountCurrency),
                  width: 140,
                  menuHeight: 320,
                  onSelected: (c) {
                    if (c != null) setState(() => _currency = c);
                  },
                  dropdownMenuEntries: [
                    for (final c in Currency.all)
                      DropdownMenuEntry(value: c, label: c.code),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('saveAccount'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
