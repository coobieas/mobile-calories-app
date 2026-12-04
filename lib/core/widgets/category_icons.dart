import 'package:material_ui/material_ui.dart';

/// Icons that categories and accounts can use, by stored name.
///
/// Stored as names (not code points) so the database stays independent of the
/// icon font. Every entry is a `const` so icon tree shaking keeps working.
const categoryIcons = <String, IconData>{
  'shopping_cart': Icons.shopping_cart,
  'restaurant': Icons.restaurant,
  'directions_bus': Icons.directions_bus,
  'directions_car': Icons.directions_car,
  'local_gas_station': Icons.local_gas_station,
  'home': Icons.home,
  'local_hospital': Icons.local_hospital,
  'checkroom': Icons.checkroom,
  'movie': Icons.movie,
  'wifi': Icons.wifi,
  'school': Icons.school,
  'card_giftcard': Icons.card_giftcard,
  'pets': Icons.pets,
  'child_care': Icons.child_care,
  'fitness_center': Icons.fitness_center,
  'flight': Icons.flight,
  'spa': Icons.spa,
  'subscriptions': Icons.subscriptions,
  'phone_iphone': Icons.phone_iphone,
  'build': Icons.build,
  'payments': Icons.payments,
  'work': Icons.work,
  'redeem': Icons.redeem,
  'savings': Icons.savings,
  'trending_up': Icons.trending_up,
  'account_balance': Icons.account_balance,
  'account_balance_wallet': Icons.account_balance_wallet,
  'credit_card': Icons.credit_card,
  'more_horiz': Icons.more_horiz,
};

IconData iconByName(String? name) => categoryIcons[name] ?? Icons.label_outline;

/// Palette offered for categories and accounts.
const categoryColors = <int>[
  0xFF43A047,
  0xFF2E7D32,
  0xFF00897B,
  0xFF00ACC1,
  0xFF1E88E5,
  0xFF3949AB,
  0xFF5E35B1,
  0xFF8E24AA,
  0xFFD81B60,
  0xFFE53935,
  0xFFF4511E,
  0xFFFB8C00,
  0xFFC0CA33,
  0xFF6D4C41,
  0xFF757575,
];
