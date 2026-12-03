import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/ids.dart';

/// A category created on first launch.
///
/// [key] is stable and language-independent: the category id is derived from
/// it (`stableId('category:<key>')`), so the same system category gets the same
/// id on every device and is not duplicated after sync.
class DefaultCategory {
  const new(
    this.key,
    this.name,
    this.kind,
    this.icon,
    this.color, {
    required this.nameEn,
  });

  final String key;

  /// Name stored in the database (Russian).
  final String name;

  /// Shown instead of [name] in other languages while the person has not
  /// renamed the category.
  final String nameEn;
  final CategoryKind kind;
  final String icon;
  final int color;
}

const defaultCategories = <DefaultCategory>[
  DefaultCategory(
    'food',
    'Продукты',
    CategoryKind.expense,
    'shopping_cart',
    0xFF43A047,
    nameEn: 'Groceries',
  ),
  DefaultCategory(
    'cafe',
    'Кафе и рестораны',
    CategoryKind.expense,
    'restaurant',
    0xFFFB8C00,
    nameEn: 'Cafes & restaurants',
  ),
  DefaultCategory(
    'transport',
    'Транспорт',
    CategoryKind.expense,
    'directions_bus',
    0xFF1E88E5,
    nameEn: 'Transport',
  ),
  DefaultCategory(
    'housing',
    'Жильё и коммуналка',
    CategoryKind.expense,
    'home',
    0xFF6D4C41,
    nameEn: 'Housing & utilities',
  ),
  DefaultCategory(
    'health',
    'Здоровье',
    CategoryKind.expense,
    'local_hospital',
    0xFFE53935,
    nameEn: 'Health',
  ),
  DefaultCategory(
    'clothes',
    'Одежда',
    CategoryKind.expense,
    'checkroom',
    0xFF8E24AA,
    nameEn: 'Clothing',
  ),
  DefaultCategory(
    'entertainment',
    'Развлечения',
    CategoryKind.expense,
    'movie',
    0xFFD81B60,
    nameEn: 'Entertainment',
  ),
  DefaultCategory(
    'communication',
    'Связь и интернет',
    CategoryKind.expense,
    'wifi',
    0xFF00ACC1,
    nameEn: 'Phone & internet',
  ),
  DefaultCategory(
    'education',
    'Образование',
    CategoryKind.expense,
    'school',
    0xFF3949AB,
    nameEn: 'Education',
  ),
  DefaultCategory(
    'gifts',
    'Подарки',
    CategoryKind.expense,
    'card_giftcard',
    0xFFF4511E,
    nameEn: 'Gifts',
  ),
  DefaultCategory(
    'other_expense',
    'Прочие расходы',
    CategoryKind.expense,
    'more_horiz',
    0xFF757575,
    nameEn: 'Other expenses',
  ),
  DefaultCategory(
    'salary',
    'Зарплата',
    CategoryKind.income,
    'payments',
    0xFF2E7D32,
    nameEn: 'Salary',
  ),
  DefaultCategory(
    'freelance',
    'Подработка',
    CategoryKind.income,
    'work',
    0xFF00897B,
    nameEn: 'Side income',
  ),
  DefaultCategory(
    'gifts_income',
    'Подарки',
    CategoryKind.income,
    'redeem',
    0xFFC0CA33,
    nameEn: 'Gifts',
  ),
  DefaultCategory(
    'interest',
    'Проценты и кешбэк',
    CategoryKind.income,
    'savings',
    0xFF5E35B1,
    nameEn: 'Interest & cashback',
  ),
  DefaultCategory(
    'other_income',
    'Прочие доходы',
    CategoryKind.income,
    'more_horiz',
    0xFF757575,
    nameEn: 'Other income',
  ),
];

final _byId = {
  for (final c in defaultCategories) stableId('category:${c.key}'): c,
};

/// Name to show for [category] in [languageCode].
///
/// System categories keep their Russian name in the database (so ids and sync
/// stay simple) and are shown in English for other languages, unless the
/// person renamed them.
String categoryDisplayName(CategoryRow category, String languageCode) {
  final system = _byId[category.id];
  if (system == null || languageCode == 'ru') return category.name;
  return category.name == system.name ? system.nameEn : category.name;
}
