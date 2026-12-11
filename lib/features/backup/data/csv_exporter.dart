import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/transactions/domain/transaction_details.dart';
import 'package:intl/intl.dart';

/// Column titles, localized by the caller.
class CsvHeaders {
  const new({
    required this.date,
    required this.account,
    required this.category,
    required this.type,
    required this.amount,
    required this.currency,
    required this.note,
    required this.income,
    required this.expense,
    required this.transfer,
  });

  final String date;
  final String account;
  final String category;
  final String type;
  final String amount;
  final String currency;
  final String note;
  final String income;
  final String expense;
  final String transfer;
}

/// Builds a CSV of operations that Excel and Google Sheets open correctly.
///
/// - UTF-8 with BOM, so Excel shows Cyrillic text;
/// - `;` separator and decimal comma for locales that use a decimal comma
///   (Excel expects that in ru/uk), `,` and decimal point otherwise;
/// - transfers become two lines, one per account.
String buildTransactionsCsv(
  List<TransactionDetails> items,
  CsvHeaders headers, {
  required String locale,
}) {
  final decimalComma =
      NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP == ',';
  final sep = decimalComma ? ';' : ',';
  final buffer = StringBuffer('﻿');

  void line(List<String> cells) {
    buffer
      ..write(cells.map((c) => _escape(c, sep)).join(sep))
      ..write('\r\n');
  }

  String amount(Money money, {required bool negative}) {
    final text = (negative ? -money : money).amount.toStringAsFixed(
      money.currency.decimals,
    );
    return decimalComma ? text.replaceAll('.', ',') : text;
  }

  final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
  line([
    headers.date,
    headers.account,
    headers.category,
    headers.type,
    headers.amount,
    headers.currency,
    headers.note,
  ]);
  for (final item in items) {
    final t = item.transaction;
    final date = dateFormat.format(t.occurredAt.toLocal());
    final money = item.amount;
    if (item.isTransfer) {
      line([
        date,
        item.accountName,
        '',
        headers.transfer,
        amount(money, negative: true),
        money.currency.code,
        t.note ?? '',
      ]);
      final incoming = item.counterpartAmount;
      if (incoming != null) {
        line([
          date,
          item.counterpartAccountName ?? '',
          '',
          headers.transfer,
          amount(incoming, negative: false),
          incoming.currency.code,
          t.note ?? '',
        ]);
      }
      continue;
    }
    line([
      date,
      item.accountName,
      if (item.category == null)
        ''
      else
        categoryDisplayName(item.category!, locale.split(RegExp('[-_]')).first),
      if (item.isIncome) headers.income else headers.expense,
      amount(money, negative: !item.isIncome),
      money.currency.code,
      t.note ?? '',
    ]);
  }
  return buffer.toString();
}

String _escape(String value, String sep) {
  // Neutralize spreadsheet formulas (CSV injection).
  var v = value;
  if (v.isNotEmpty &&
      '=+-@\t\r'.contains(v[0]) &&
      double.tryParse(v.replaceAll(',', '.')) == null) {
    v = "'$v";
  }
  if (v.contains(sep) ||
      v.contains('"') ||
      v.contains('\n') ||
      v.contains('\r')) {
    return '"${v.replaceAll('"', '""')}"';
  }
  return v;
}
