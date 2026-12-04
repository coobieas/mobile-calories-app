import 'package:drift/drift.dart' show Value;
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:finance_app/features/transactions/domain/transaction_search.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/rows.dart';

void main() {
  final cafe = categoryRow(stableId('category:cafe'))
      .copyWith(name: 'Кафе и рестораны');
  final item = TransactionDetails(
    transaction: txRow(
      type: TransactionType.expense,
      amount: 12050,
      at: DateTime.utc(2026, 12),
    ).copyWith(note: const Value('Обед')),
    accountName: 'Карта',
    category: cafe,
  );

  bool find(String q, [String lang = 'en']) => matchesSearch(item, q, lang);

  test('matches note, account and both category names', () {
    expect(find('обед'), isTrue);
    expect(find('КАРТА'), isTrue);
    expect(find('restaurants'), isTrue);
    expect(find('кафе'), isTrue); // stored Russian name in English UI
    expect(find('такси'), isFalse);
  });

  test('matches amounts by leading digits, with comma or dot', () {
    expect(find('120'), isTrue);
    expect(find('120,5'), isTrue);
    expect(find('120.50'), isTrue);
    expect(find('120.51'), isFalse);
    expect(find('20'), isFalse);
  });

  test('every word must match', () {
    expect(find('кафе 120'), isTrue);
    expect(find('кафе 99'), isFalse);
    expect(find('   '), isTrue);
  });
}
