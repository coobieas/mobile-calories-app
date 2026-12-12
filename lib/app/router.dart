import 'package:finance_app/app/home_shell.dart';
import 'package:finance_app/features/accounts/presentation/accounts_screen.dart';
import 'package:finance_app/features/backup/presentation/backup_screen.dart';
import 'package:finance_app/features/budgets/presentation/budgets_screen.dart';
import 'package:finance_app/features/categories/presentation/categories_screen.dart';
import 'package:finance_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:finance_app/features/rates/presentation/rates_screen.dart';
import 'package:finance_app/features/recurring/presentation/recurring_screen.dart';
import 'package:finance_app/features/reports/presentation/reports_screen.dart';
import 'package:finance_app/features/settings/presentation/privacy_screen.dart';
import 'package:finance_app/features/settings/presentation/settings_screen.dart';
import 'package:finance_app/features/transactions/presentation/transaction_form_screen.dart';
import 'package:finance_app/features/transactions/presentation/transactions_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Routes {
  static const dashboard = '/';
  static const transactions = '/transactions';
  static const accounts = '/accounts';
  static const reports = '/reports';
  static const settings = '/settings';
  static const newTransaction = '/transaction/new';
  static String editTransaction(String id) => '/transaction/$id';
  static String copyTransaction(String id) => '/transaction/new?copy=$id';
  static const categories = '/categories';
  static const budgets = '/budgets';
  static const rates = '/rates';
  static const recurring = '/recurring';
  static const backup = '/backup';
  static const privacy = '/privacy';

  /// Operations of one account or category (with its subcategories) in a
  /// month, opened from accounts and reports.
  static String filteredTransactions({
    required String title,
    required DateTime month,
    String? accountId,
    String? categoryId,
  }) => Uri(
    path: '/operations',
    queryParameters: {
      'title': title,
      'month': '${month.year}-${month.month}',
      'account': ?accountId,
      'category': ?categoryId,
    },
  ).toString();
}

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.dashboard,
    routes: [
      GoRoute(
        path: Routes.newTransaction,
        builder: (context, state) => TransactionFormScreen(
          initialKind: state.extra is EntryKind
              ? state.extra! as EntryKind
              : null,
          copyOf: state.uri.queryParameters['copy'],
        ),
      ),
      GoRoute(
        path: '/transaction/:id',
        builder: (context, state) =>
            TransactionFormScreen(transactionId: state.pathParameters['id']),
      ),
      GoRoute(
        path: Routes.categories,
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: Routes.budgets,
        builder: (context, state) => const BudgetsScreen(),
      ),
      GoRoute(
        path: Routes.recurring,
        builder: (context, state) => const RecurringScreen(),
      ),
      GoRoute(
        path: Routes.rates,
        builder: (context, state) => const RatesScreen(),
      ),
      GoRoute(
        path: Routes.backup,
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/operations',
        builder: (context, state) {
          final q = state.uri.queryParameters;
          final parts = (q['month'] ?? '').split('-');
          final year = int.tryParse(parts.first);
          final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
          return TransactionsScreen(
            title: q['title'],
            accountId: q['account'],
            categoryId: q['category'],
            initialMonth: year != null && month != null
                ? DateTime(year, month)
                : null,
          );
        },
      ),
      GoRoute(
        path: Routes.privacy,
        builder: (context, state) => const PrivacyScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.dashboard,
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (context, state) => const TransactionsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.accounts,
                builder: (context, state) => const AccountsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.reports,
                builder: (context, state) => const ReportsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
