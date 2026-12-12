import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(appDatabaseProvider)),
);

/// All active categories, both kinds.
final categoriesProvider = StreamProvider<List<CategoryRow>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchAll(),
);

/// Every category including archived ones, to label old operations.
final allCategoriesProvider = StreamProvider<List<CategoryRow>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchEverything(),
);

class CategoriesRepository {
  new(this._db);

  final AppDatabase _db;

  /// Active categories of one kind, in display order.
  Stream<List<CategoryRow>> watchByKind(CategoryKind kind) {
    return (_activeQuery()..where((c) => c.kind.equalsValue(kind))).watch();
  }

  Stream<List<CategoryRow>> watchAll() => _activeQuery().watch();

  Stream<List<CategoryRow>> watchEverything() =>
      (_db.select(_db.categories)..where((c) => c.deletedAt.isNull())).watch();

  /// Creates a category. [parentId] makes it a subcategory (one level only).
  Future<String> create({
    required String name,
    required CategoryKind kind,
    String? parentId,
    String? icon,
    int? color,
  }) {
    return _db.transaction(() async {
      if (parentId != null) await _checkParent(parentId, kind);
      final maxOrder = _db.categories.sortOrder.max();
      final last = await (_db.selectOnly(
        _db.categories,
      )..addColumns([maxOrder])).getSingle();
      final row = await _db
          .into(_db.categories)
          .insertReturning(
            CategoriesCompanion.insert(
              name: name.trim(),
              kind: kind,
              parentId: Value(parentId),
              icon: Value(icon),
              color: Value(color),
              sortOrder: Value((last.read(maxOrder) ?? 0) + 1),
            ),
          );
      return row.id;
    });
  }

  Future<void> edit(
    String id, {
    required String name,
    String? icon,
    int? color,
  }) {
    return (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name.trim()),
        icon: Value(icon),
        color: Value(color),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  /// Hides a category from pickers. Past operations keep it for history.
  Future<void> archive(String id) {
    return (_db.update(
      _db.categories,
    )..where((c) => c.id.equals(id) | c.parentId.equals(id))).write(
      CategoriesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(nowUtc()),
      ),
    );
  }

  Future<void> _checkParent(String parentId, CategoryKind kind) async {
    final parent = await (_db.select(
      _db.categories,
    )..where((c) => c.id.equals(parentId))).getSingleOrNull();
    if (parent == null) throw ArgumentError('Parent category not found');
    if (parent.parentId != null) {
      throw ArgumentError('Only one level of subcategories is allowed');
    }
    if (parent.kind != kind) {
      throw ArgumentError('Subcategory must have the same kind as its parent');
    }
  }

  SimpleSelectStatement<$CategoriesTable, CategoryRow> _activeQuery() {
    return _db.select(_db.categories)
      ..where((c) => c.deletedAt.isNull() & c.isArchived.equals(false))
      ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
  }
}
