import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';

/// Whether [item] matches the search [query]: words in the note, category or
/// account names (case-insensitive), or digits of the amount.
///
/// Every word of the query must match somewhere, so "кафе 120" finds a cafe
/// expense of 120.
bool matchesSearch(TransactionDetails item, String query, String language) {
  final words = query.toLowerCase().trim().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return true;
  final category = item.category;
  final text = [
    item.transaction.note,
    item.accountName,
    item.counterpartAccountName,
    if (category != null) categoryDisplayName(category, language),
    // The stored name too, so a Russian word still finds a system category.
    category?.name,
  ].whereType<String>().join('\n').toLowerCase();
  final amounts = [item.amount, ?item.counterpartAmount].expand(
    // Both "120.5" and "120.50" should find 120,50.
    (m) => [m.amount.toString(), m.amount.toStringAsFixed(m.currency.decimals)],
  );
  return words.every((word) {
    if (text.contains(word)) return true;
    final number = word.replaceAll(',', '.');
    return RegExp(r'^\d+(\.\d*)?$').hasMatch(number) &&
        amounts.any((a) => a.startsWith(number));
  });
}
