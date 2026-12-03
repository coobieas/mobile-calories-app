import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(appDatabaseProvider)),
);

class CategoriesRepository {
  new(this._db);

  final AppDatabase _db;

  /// Active categories of one kind, in display order.
  Stream<List<CategoryRow>> watchByKind(CategoryKind kind) {
    final query = _db.select(_db.categories)
      ..where(
        (c) =>
            c.kind.equalsValue(kind) &
            c.deletedAt.isNull() &
            c.isArchived.equals(false),
      )
      ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
    return query.watch();
  }
}
