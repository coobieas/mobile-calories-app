import 'package:finance_app/app/router.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/widgets/category_icons.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:finance_app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class TransactionTile extends StatelessWidget {
  const new({required this.item, this.showDate = true, super.key});

  final TransactionDetails item;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final colors = Theme.of(context).colorScheme;
    final category = item.category;
    final note = item.transaction.note;

    final String title;
    final IconData icon;
    Color? iconColor;
    if (item.isTransfer) {
      title = '${item.accountName} → ${item.counterpartAccountName ?? '?'}';
      icon = Icons.swap_horiz;
    } else {
      final language = Localizations.localeOf(context).languageCode;
      title = category != null
          ? categoryDisplayName(category, language)
          : (item.isIncome ? l10n.income : l10n.expense);
      icon = category == null
          ? (item.isIncome ? Icons.arrow_downward : Icons.arrow_upward)
          : iconByName(category.icon);
      if (category?.color != null) iconColor = Color(category!.color!);
    }
    final subtitle = [
      if (!item.isTransfer) item.accountName,
      if (showDate)
        DateFormat.MMMd(locale).format(item.transaction.occurredAt.toLocal()),
      ?note,
    ].join(' · ');

    // Income gets an explicit "+" so the direction does not rely on colour.
    final amount = item.isTransfer
        ? item.amount.format(locale: locale)
        : item.isIncome
        ? '+${item.amount.format(locale: locale)}'
        : item.signedAmount.format(locale: locale);
    final received = item.counterpartAmount;
    final showReceived =
        item.isTransfer &&
        received != null &&
        received.currency != item.amount.currency;

    return ListTile(
      onTap: () => context.push(Routes.editTransaction(item.id)),
      leading: CircleAvatar(
        backgroundColor: (iconColor ?? colors.primary).withValues(alpha: 0.15),
        child: Icon(icon, color: iconColor ?? colors.primary),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text.rich(
        TextSpan(
          children: [
            if (item.transaction.recurringRuleId != null) ...[
              // Marks operations recorded by a recurring payment.
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(
                  Icons.event_repeat,
                  size: 14,
                  semanticLabel: l10n.recurring,
                ),
              ),
              const TextSpan(text: ' '),
            ],
            TextSpan(text: subtitle),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            amount,
            style: TextStyle(
              color: item.isTransfer
                  ? null
                  : (item.isIncome ? colors.primary : colors.error),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (showReceived)
            Text(
              '→ ${received.format(locale: locale)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}
