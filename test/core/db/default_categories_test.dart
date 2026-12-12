import 'package:finance_app/core/db/default_categories.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_database.dart';

void main() {
  test('system categories are shown in English unless renamed', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final rows = await db.select(db.categories).get();
    final food = rows.firstWhere((c) => c.name == 'Продукты');

    expect(categoryDisplayName(food, 'ru'), 'Продукты');
    expect(categoryDisplayName(food, 'en'), 'Groceries');

    final renamed = food.copyWith(name: 'Еда');
    expect(categoryDisplayName(renamed, 'en'), 'Еда');
  });

  test('every system category has an English name', () {
    for (final c in defaultCategories) {
      expect(c.nameEn, isNotEmpty, reason: c.key);
    }
  });
}
