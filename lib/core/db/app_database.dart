import 'package:drift/drift.dart';
import 'package:finance_app/core/db/default_categories.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/ids.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    Budgets,
    ExchangeRates,
    Settings,
    RecurringRules,
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  /// Bump on every schema change, add a step to [migration] and run
  /// `dart run drift_dev make-migrations` to snapshot the schema.
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seed();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _seed() async {
    await batch((b) {
      b
        ..insertAll(categories, [
          for (final (index, c) in defaultCategories.indexed)
            CategoriesCompanion.insert(
              id: Value(stableId('category:${c.key}')),
              name: c.name,
              kind: c.kind,
              icon: Value(c.icon),
              color: Value(c.color),
              sortOrder: Value(index),
            ),
        ])
        ..insert(
          settings,
          SettingsCompanion.insert(id: const Value(localUserId)),
        );
    });
  }
}
