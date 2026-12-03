// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Finance';

  @override
  String get navDashboard => 'Overview';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get dashboardTotal => 'Total balance';

  @override
  String get dashboardRecent => 'Recent transactions';

  @override
  String get accountsEmpty => 'No accounts yet. Add your first one.';

  @override
  String get accountsAdd => 'Add account';

  @override
  String get accountName => 'Name';

  @override
  String get accountCurrency => 'Currency';

  @override
  String get accountInitialBalance => 'Initial balance';

  @override
  String get accountTypeCash => 'Cash';

  @override
  String get accountTypeCard => 'Card';

  @override
  String get accountTypeBank => 'Bank account';

  @override
  String get accountTypeSavings => 'Savings';

  @override
  String get transactionsEmpty => 'No transactions yet.';

  @override
  String get transfer => 'Transfer';

  @override
  String get reportsComingSoon =>
      'Charts by category and month will appear here.';

  @override
  String get settingsBaseCurrency => 'Main currency';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String get requiredField => 'Required';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get transactionsAdd => 'Add transaction';

  @override
  String get income => 'Income';

  @override
  String get expense => 'Expense';

  @override
  String get amount => 'Amount';

  @override
  String get account => 'Account';

  @override
  String get category => 'Category';

  @override
  String get note => 'Note';

  @override
  String get needAccountFirst => 'Add an account first';
}
