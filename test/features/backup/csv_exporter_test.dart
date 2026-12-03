import 'package:drift/drift.dart' show Value;
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/backup/data/csv_exporter.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/rows.dart';

const headers = CsvHeaders(
  date: 'Date',
  account: 'Account',
  category: 'Category',
  type: 'Type',
  amount: 'Amount',
  currency: 'Currency',
  note: 'Note',
  income: 'Income',
  expense: 'Expense',
  transfer: 'Transfer',
);

void main() {
  final day = DateTime(2026, 12, 1, 9, 30);
  final items = [
    TransactionDetails(
      transaction: txRow(
        type: TransactionType.expense,
        amount: 12550,
        at: day,
        categoryId: 'food',
      ).copyWith(note: const Value('Milk; "fresh"')),
      accountName: 'Card',
      category: categoryRow('Food'),
    ),
    TransactionDetails(
      transaction: txRow(
        type: TransactionType.expense,
        amount: 41000,
        at: day,
        transferGroupId: 'g',
      ),
      accountName: 'Card',
      counterpartAccountName: 'Cash USD',
      counterpartAmount: const Money(1000, Currency.usd),
    ),
    TransactionDetails(
      transaction: txRow(
        type: TransactionType.income,
        amount: 100,
        at: day,
      ).copyWith(note: const Value('=HYPERLINK("x")')),
      accountName: 'Card',
    ),
  ];

  test('ru: BOM, semicolons, decimal comma, quoting', () {
    final csv = buildTransactionsCsv(items, headers, locale: 'ru');
    expect(csv.startsWith('﻿'), isTrue);
    final lines = csv.substring(1).split('\r\n');
    expect(lines[0], 'Date;Account;Category;Type;Amount;Currency;Note');
    expect(
      lines[1],
      '2026-12-01 09:30;Card;Food;Expense;-125,50;UAH;"Milk; ""fresh"""',
    );
  });

  test('transfers become two lines', () {
    final lines = buildTransactionsCsv(
      items,
      headers,
      locale: 'en',
    ).split('\r\n');
    expect(lines[2], '2026-12-01 09:30,Card,,Transfer,-410.00,UAH,');
    expect(lines[3], '2026-12-01 09:30,Cash USD,,Transfer,10.00,USD,');
  });

  test('neutralizes spreadsheet formulas', () {
    final lines = buildTransactionsCsv(
      items,
      headers,
      locale: 'en',
    ).split('\r\n');
    expect(lines[4], contains("\"'=HYPERLINK(\"\"x\"\")\""));
    expect(lines[4], contains(',1.00,'));
  });
}
