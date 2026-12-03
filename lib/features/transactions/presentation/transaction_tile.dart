import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class TransactionTile extends StatelessWidget {
  const new({required this.transaction, super.key});

  final TransactionRow transaction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final isIncome = transaction.type == TransactionType.income;
    final money = Money(
      isIncome ? transaction.amountMinor : -transaction.amountMinor,
      Currency.of(transaction.currency),
    );
    final isTransfer = transaction.transferGroupId != null;
    final colors = Theme.of(context).colorScheme;
    final title =
        transaction.note ??
        (isTransfer ? l10n.transfer : (isIncome ? l10n.income : l10n.expense));
    return ListTile(
      leading: Icon(
        isTransfer
            ? Icons.swap_horiz
            : (isIncome ? Icons.arrow_downward : Icons.arrow_upward),
      ),
      title: Text(title),
      subtitle: Text(DateFormat.yMMMd(locale).format(transaction.occurredAt)),
      trailing: Text(
        money.format(locale: locale),
        style: TextStyle(
          color: isTransfer ? null : (isIncome ? colors.primary : colors.error),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
