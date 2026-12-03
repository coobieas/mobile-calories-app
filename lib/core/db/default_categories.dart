import 'package:finance_app/core/db/tables.dart';

/// A category created on first launch.
///
/// [key] is stable and language-independent: the category id is derived from
/// it (`stableId('category:<key>')`), so the same system category gets the same
/// id on every device and is not duplicated after sync.
class DefaultCategory {
  const new(this.key, this.name, this.kind, this.icon, this.color);

  final String key;
  final String name;
  final CategoryKind kind;
  final String icon;
  final int color;
}

// Names are Russian for now; localizing system categories is tracked in the
// README roadmap.
const defaultCategories = <DefaultCategory>[
  DefaultCategory(
    'food',
    'Продукты',
    CategoryKind.expense,
    'shopping_cart',
    0xFF43A047,
  ),
  DefaultCategory(
    'cafe',
    'Кафе и рестораны',
    CategoryKind.expense,
    'restaurant',
    0xFFFB8C00,
  ),
  DefaultCategory(
    'transport',
    'Транспорт',
    CategoryKind.expense,
    'directions_bus',
    0xFF1E88E5,
  ),
  DefaultCategory(
    'housing',
    'Жильё и коммуналка',
    CategoryKind.expense,
    'home',
    0xFF6D4C41,
  ),
  DefaultCategory(
    'health',
    'Здоровье',
    CategoryKind.expense,
    'local_hospital',
    0xFFE53935,
  ),
  DefaultCategory(
    'clothes',
    'Одежда',
    CategoryKind.expense,
    'checkroom',
    0xFF8E24AA,
  ),
  DefaultCategory(
    'entertainment',
    'Развлечения',
    CategoryKind.expense,
    'movie',
    0xFFD81B60,
  ),
  DefaultCategory(
    'communication',
    'Связь и интернет',
    CategoryKind.expense,
    'wifi',
    0xFF00ACC1,
  ),
  DefaultCategory(
    'education',
    'Образование',
    CategoryKind.expense,
    'school',
    0xFF3949AB,
  ),
  DefaultCategory(
    'gifts',
    'Подарки',
    CategoryKind.expense,
    'card_giftcard',
    0xFFF4511E,
  ),
  DefaultCategory(
    'other_expense',
    'Прочие расходы',
    CategoryKind.expense,
    'more_horiz',
    0xFF757575,
  ),
  DefaultCategory(
    'salary',
    'Зарплата',
    CategoryKind.income,
    'payments',
    0xFF2E7D32,
  ),
  DefaultCategory(
    'freelance',
    'Подработка',
    CategoryKind.income,
    'work',
    0xFF00897B,
  ),
  DefaultCategory(
    'gifts_income',
    'Подарки',
    CategoryKind.income,
    'redeem',
    0xFFC0CA33,
  ),
  DefaultCategory(
    'interest',
    'Проценты и кешбэк',
    CategoryKind.income,
    'savings',
    0xFF5E35B1,
  ),
  DefaultCategory(
    'other_income',
    'Прочие доходы',
    CategoryKind.income,
    'more_horiz',
    0xFF757575,
  ),
];
