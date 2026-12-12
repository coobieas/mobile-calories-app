// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get account => 'Account';

  @override
  String get accountCurrency => 'Currency';

  @override
  String get accountDeletedOperation =>
      'This operation belongs to a deleted account. It can only be deleted.';

  @override
  String get accountInitialBalance => 'Initial balance';

  @override
  String get accountName => 'Name';

  @override
  String get accountOperations => 'Operations';

  @override
  String get accountTypeBank => 'Bank account';

  @override
  String get accountTypeCard => 'Card';

  @override
  String get accountTypeCash => 'Cash';

  @override
  String get accountTypeSavings => 'Savings';

  @override
  String get accountsAdd => 'Add account';

  @override
  String get accountsEmpty => 'No accounts yet. Add your first one.';

  @override
  String get addBudget => 'Add budget';

  @override
  String get addCategory => 'Add category';

  @override
  String get addSubcategory => 'Add subcategory';

  @override
  String get adjustBalance => 'Correct balance';

  @override
  String get adjustBalanceHint =>
      'Enter how much is on the account now. The starting balance changes so that the total matches; reports are not affected.';

  @override
  String get allExpenses => 'All expenses';

  @override
  String get amount => 'Amount';

  @override
  String get appLock => 'App lock';

  @override
  String get appLockHint => 'Fingerprint, face or device passcode';

  @override
  String get appTitle => 'Finance';

  @override
  String get appVersion => 'Version';

  @override
  String get archive => 'Archive';

  @override
  String get archiveAccount => 'Archive';

  @override
  String get archiveAccountMessage =>
      'The account is hidden from lists and from the total balance. Its operations stay; you can restore it later.';

  @override
  String get archiveCategory => 'Archive category?';

  @override
  String get archiveCategoryMessage =>
      'It disappears from pickers. Past transactions keep it.';

  @override
  String get archivedAccounts => 'Archived';

  @override
  String get backupCreated => 'Backup saved';

  @override
  String get backupExplanation =>
      'Your data is stored only on this phone. Save an encrypted backup to Files, iCloud Drive, Google Drive or send it to yourself, so you can restore it on a new phone.';

  @override
  String backupLast(String date) {
    return 'Last backup: $date';
  }

  @override
  String get backupNever => 'No backups yet';

  @override
  String get backupPasswordHint =>
      'The backup is encrypted with this password. Without it the file cannot be restored.';

  @override
  String get backupPasswordTitle => 'Backup password';

  @override
  String get backupReminderBody =>
      'Data lives only on this phone. Tap to save a copy.';

  @override
  String get backupReminderTitle => 'Time to make a backup';

  @override
  String get backupSubtitle => 'Backup, restore, CSV export';

  @override
  String get backupTitle => 'Backup and export';

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String budgetUsedPercent(int percent) {
    return '$percent% used';
  }

  @override
  String get budgets => 'Budgets';

  @override
  String get budgetsEmpty =>
      'No budgets yet. Set a monthly limit for a category or all expenses.';

  @override
  String get cancel => 'Cancel';

  @override
  String get categories => 'Categories';

  @override
  String get category => 'Category';

  @override
  String get clearSearch => 'Clear';

  @override
  String colorOption(int index) {
    return 'Colour $index';
  }

  @override
  String get createBackup => 'Create backup';

  @override
  String get csvDate => 'Date';

  @override
  String get csvType => 'Type';

  @override
  String get currentBalance => 'Current balance';

  @override
  String get dashboardRecent => 'Recent transactions';

  @override
  String get dashboardTotal => 'Total balance';

  @override
  String get dashboardUpcoming => 'Upcoming payments';

  @override
  String get delete => 'Delete';

  @override
  String get deleteAccount => 'Delete account?';

  @override
  String get deleteAccountMessage =>
      'The account disappears from the list. Its transactions stay in history.';

  @override
  String get deleteBudget => 'Delete budget?';

  @override
  String get deleteTransaction => 'Delete transaction?';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get editCategory => 'Edit category';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get everyDay => 'Every day';

  @override
  String get everyMonth => 'Every month';

  @override
  String get everyWeek => 'Every week';

  @override
  String get everyYear => 'Every year';

  @override
  String get exchangeRates => 'Exchange rates';

  @override
  String get expense => 'Expense';

  @override
  String get expensesByCategory => 'Expenses by category';

  @override
  String get exportCsvAll => 'Export all transactions to CSV';

  @override
  String get exportCsvMonth => 'Export this month to CSV';

  @override
  String get fromAccount => 'From account';

  @override
  String get income => 'Income';

  @override
  String get incomeVsExpenses => 'Income and expenses by month';

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get lockAfter => 'Lock after';

  @override
  String get lockImmediately => 'Immediately';

  @override
  String lockMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get lockReason => 'Unlock your finances';

  @override
  String get lockTitle => 'Finances are locked';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockUnsupported => 'Set up a screen lock on this device first';

  @override
  String get manualRate => 'Manual rate for today';

  @override
  String get missingRatesHint =>
      'Some amounts are not converted yet: no exchange rate. Connect to the internet or set the rate manually.';

  @override
  String get monthExpenses => 'Expenses this month';

  @override
  String get monthIncome => 'Income this month';

  @override
  String get monthlyLimit => 'Monthly limit';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navDashboard => 'Overview';

  @override
  String get navReports => 'Reports';

  @override
  String get navSettings => 'Settings';

  @override
  String get navTransactions => 'Transactions';

  @override
  String get needAccountFirst => 'Add an account first';

  @override
  String get net => 'Balance';

  @override
  String get noExpenses => 'No expenses this month';

  @override
  String get note => 'Note';

  @override
  String get ok => 'OK';

  @override
  String get password => 'Password';

  @override
  String get passwordMismatch => 'Passwords don\'t match';

  @override
  String get passwordRepeat => 'Repeat password';

  @override
  String passwordTooShort(int count) {
    return 'At least $count characters';
  }

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyText =>
      'Your financial data stays on your device.\n\n• Accounts, transactions, categories and budgets are stored only on this phone, in an encrypted database. The encryption key is kept in the iOS Keychain or Android Keystore.\n• The app has no accounts, no ads and no analytics. Your data is not sent to us or to third parties.\n• To convert currencies, the app downloads public exchange rates from frankfurter.dev. The request contains only currency codes, never your amounts or notes.\n• Backups and CSV files are created only when you ask, and you choose where to save them. Backups are encrypted with your password.\n• Deleting the app deletes all data on the phone. Keep a backup if you want to restore it later.\n\nQuestions: see the contact in the store listing.';

  @override
  String get ratesFailed =>
      'Could not update rates. Check the internet connection.';

  @override
  String ratesLastUpdated(String date) {
    return 'Updated $date';
  }

  @override
  String get ratesNeverUpdated => 'Rates have not been downloaded yet';

  @override
  String get ratesNoForeignAccounts => 'All accounts are in the main currency.';

  @override
  String get ratesNothingToUpdate => 'Nothing to update';

  @override
  String get ratesSourceNote =>
      'Rates: frankfurter.dev (central bank reference rates), downloaded once a day. A manual rate overrides the downloaded one for that day.';

  @override
  String get ratesUpdated => 'Rates updated';

  @override
  String get receivedAmount => 'Amount received';

  @override
  String get recurring => 'Recurring payments';

  @override
  String get recurringAdd => 'Add recurring payment';

  @override
  String recurringCreated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recurring operations recorded',
      one: '1 recurring operation recorded',
    );
    return '$_temp0';
  }

  @override
  String get recurringDelete => 'Stop this recurring payment?';

  @override
  String get recurringDeleteHint => 'Operations already recorded stay.';

  @override
  String get recurringEdit => 'Edit recurring payment';

  @override
  String get recurringEmpty =>
      'No recurring payments. Add rent, subscriptions or salary and they will be recorded automatically.';

  @override
  String get recurringEnded => 'Finished';

  @override
  String recurringNext(String date) {
    return 'Next: $date';
  }

  @override
  String get recurringRepeat => 'Repeats';

  @override
  String get recurringStart => 'First payment';

  @override
  String recurringWillCreate(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payments will be recorded right away, the first on $date',
      one: '1 payment will be recorded right away ($date)',
    );
    return '$_temp0';
  }

  @override
  String get refresh => 'Refresh';

  @override
  String get rename => 'Rename';

  @override
  String get repeatTransaction => 'Repeat today';

  @override
  String get requiredField => 'Required';

  @override
  String get restore => 'Restore';

  @override
  String get restoreBackup => 'Restore from backup';

  @override
  String get restoreConfirmBody =>
      'All current data on this phone will be replaced with the backup.';

  @override
  String get restoreConfirmTitle => 'Replace all data?';

  @override
  String get restoreDone => 'Data restored';

  @override
  String get restoreInvalidFile => 'This is not a backup file or it is damaged';

  @override
  String get restoreNewerVersion =>
      'The backup was made by a newer version. Update the app.';

  @override
  String get restoreWrongPassword => 'Wrong password';

  @override
  String get save => 'Save';

  @override
  String get searchHint => 'Note, category, account or amount';

  @override
  String get searchNothing => 'Nothing found';

  @override
  String get searchTransactions => 'Search';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsBaseCurrency => 'Main currency';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsSecurity => 'Security';

  @override
  String get tapToSetManualRate => 'Tap to set manually';

  @override
  String get toAccount => 'To account';

  @override
  String get transactionDeleted => 'Operation deleted';

  @override
  String get transactionsAdd => 'Add transaction';

  @override
  String get transactionsEmpty => 'No transactions yet.';

  @override
  String get transfer => 'Transfer';

  @override
  String get unarchive => 'Restore';

  @override
  String get uncategorized => 'No category';

  @override
  String get undo => 'Undo';

  @override
  String get welcomeBody =>
      'Choose the currency for totals and reports, then add your first account: a card, cash or savings.';

  @override
  String get welcomeTitle => 'Welcome!';
}
