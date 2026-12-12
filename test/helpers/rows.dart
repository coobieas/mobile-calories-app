import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';

final _t0 = DateTime.utc(2026);

TransactionRow txRow({
  required TransactionType type,
  required int amount,
  required DateTime at,
  String currency = 'UAH',
  String accountId = 'a1',
  String? categoryId,
  String? transferGroupId,
  String id = 'id',
}) => TransactionRow(
  id: '$id-$type-$amount-$at',
  userId: localUserId,
  createdAt: _t0,
  updatedAt: _t0,
  type: type,
  accountId: accountId,
  categoryId: categoryId,
  amountMinor: amount,
  currency: currency,
  occurredAt: at.toUtc(),
  transferGroupId: transferGroupId,
);

CategoryRow categoryRow(
  String id, {
  CategoryKind kind = CategoryKind.expense,
  String? parentId,
}) => CategoryRow(
  id: id,
  userId: localUserId,
  createdAt: _t0,
  updatedAt: _t0,
  name: id,
  kind: kind,
  parentId: parentId,
  isArchived: false,
  sortOrder: 0,
);
