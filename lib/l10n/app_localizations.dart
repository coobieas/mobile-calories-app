import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @accountCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get accountCurrency;

  /// No description provided for @accountDeletedOperation.
  ///
  /// In en, this message translates to:
  /// **'This operation belongs to a deleted account. It can only be deleted.'**
  String get accountDeletedOperation;

  /// No description provided for @accountInitialBalance.
  ///
  /// In en, this message translates to:
  /// **'Initial balance'**
  String get accountInitialBalance;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountName;

  /// No description provided for @accountOperations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get accountOperations;

  /// No description provided for @accountTypeBank.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get accountTypeBank;

  /// No description provided for @accountTypeCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get accountTypeCard;

  /// No description provided for @accountTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get accountTypeCash;

  /// No description provided for @accountTypeSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get accountTypeSavings;

  /// No description provided for @accountsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountsAdd;

  /// No description provided for @accountsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No accounts yet. Add your first one.'**
  String get accountsEmpty;

  /// No description provided for @addBudget.
  ///
  /// In en, this message translates to:
  /// **'Add budget'**
  String get addBudget;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @addSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Add subcategory'**
  String get addSubcategory;

  /// No description provided for @adjustBalance.
  ///
  /// In en, this message translates to:
  /// **'Correct balance'**
  String get adjustBalance;

  /// No description provided for @adjustBalanceHint.
  ///
  /// In en, this message translates to:
  /// **'Enter how much is on the account now. The starting balance changes so that the total matches; reports are not affected.'**
  String get adjustBalanceHint;

  /// No description provided for @allExpenses.
  ///
  /// In en, this message translates to:
  /// **'All expenses'**
  String get allExpenses;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @appLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLock;

  /// No description provided for @appLockHint.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint, face or device passcode'**
  String get appLockHint;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Finance'**
  String get appTitle;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appVersion;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @archiveAccount.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archiveAccount;

  /// No description provided for @archiveAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'The account is hidden from lists and from the total balance. Its operations stay; you can restore it later.'**
  String get archiveAccountMessage;

  /// No description provided for @archiveCategory.
  ///
  /// In en, this message translates to:
  /// **'Archive category?'**
  String get archiveCategory;

  /// No description provided for @archiveCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'It disappears from pickers. Past transactions keep it.'**
  String get archiveCategoryMessage;

  /// No description provided for @archivedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archivedAccounts;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupCreated;

  /// No description provided for @backupExplanation.
  ///
  /// In en, this message translates to:
  /// **'Your data is stored only on this phone. Save an encrypted backup to Files, iCloud Drive, Google Drive or send it to yourself, so you can restore it on a new phone.'**
  String get backupExplanation;

  /// No description provided for @backupLast.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date}'**
  String backupLast(String date);

  /// No description provided for @backupNever.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get backupNever;

  /// No description provided for @backupPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'The backup is encrypted with this password. Without it the file cannot be restored.'**
  String get backupPasswordHint;

  /// No description provided for @backupPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPasswordTitle;

  /// No description provided for @backupReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Data lives only on this phone. Tap to save a copy.'**
  String get backupReminderBody;

  /// No description provided for @backupReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to make a backup'**
  String get backupReminderTitle;

  /// No description provided for @backupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Backup, restore, CSV export'**
  String get backupSubtitle;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup and export'**
  String get backupTitle;

  /// No description provided for @budgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetLeft(String amount);

  /// No description provided for @budgetOver.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String budgetOver(String amount);

  /// No description provided for @budgetUsedPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used'**
  String budgetUsedPercent(int percent);

  /// No description provided for @budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// No description provided for @budgetsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet. Set a monthly limit for a category or all expenses.'**
  String get budgetsEmpty;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearSearch;

  /// No description provided for @colorOption.
  ///
  /// In en, this message translates to:
  /// **'Colour {index}'**
  String colorOption(int index);

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get createBackup;

  /// No description provided for @csvDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get csvDate;

  /// No description provided for @csvType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get csvType;

  /// No description provided for @currentBalance.
  ///
  /// In en, this message translates to:
  /// **'Current balance'**
  String get currentBalance;

  /// No description provided for @dashboardRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get dashboardRecent;

  /// No description provided for @dashboardTotal.
  ///
  /// In en, this message translates to:
  /// **'Total balance'**
  String get dashboardTotal;

  /// No description provided for @dashboardUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming payments'**
  String get dashboardUpcoming;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get deleteAccount;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'The account disappears from the list. Its transactions stay in history.'**
  String get deleteAccountMessage;

  /// No description provided for @deleteBudget.
  ///
  /// In en, this message translates to:
  /// **'Delete budget?'**
  String get deleteBudget;

  /// No description provided for @deleteTransaction.
  ///
  /// In en, this message translates to:
  /// **'Delete transaction?'**
  String get deleteTransaction;

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get editBudget;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorGeneric;

  /// No description provided for @everyDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get everyDay;

  /// No description provided for @everyMonth.
  ///
  /// In en, this message translates to:
  /// **'Every month'**
  String get everyMonth;

  /// No description provided for @everyWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get everyWeek;

  /// No description provided for @everyYear.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get everyYear;

  /// No description provided for @exchangeRates.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get exchangeRates;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @expensesByCategory.
  ///
  /// In en, this message translates to:
  /// **'Expenses by category'**
  String get expensesByCategory;

  /// No description provided for @exportCsvAll.
  ///
  /// In en, this message translates to:
  /// **'Export all transactions to CSV'**
  String get exportCsvAll;

  /// No description provided for @exportCsvMonth.
  ///
  /// In en, this message translates to:
  /// **'Export this month to CSV'**
  String get exportCsvMonth;

  /// No description provided for @fromAccount.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get fromAccount;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @incomeVsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Income and expenses by month'**
  String get incomeVsExpenses;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount'**
  String get invalidAmount;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @lockAfter.
  ///
  /// In en, this message translates to:
  /// **'Lock after'**
  String get lockAfter;

  /// No description provided for @lockImmediately.
  ///
  /// In en, this message translates to:
  /// **'Immediately'**
  String get lockImmediately;

  /// No description provided for @lockMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String lockMinutes(int minutes);

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock your finances'**
  String get lockReason;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Finances are locked'**
  String get lockTitle;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock on this device first'**
  String get lockUnsupported;

  /// No description provided for @manualRate.
  ///
  /// In en, this message translates to:
  /// **'Manual rate for today'**
  String get manualRate;

  /// No description provided for @missingRatesHint.
  ///
  /// In en, this message translates to:
  /// **'Some amounts are not converted yet: no exchange rate. Connect to the internet or set the rate manually.'**
  String get missingRatesHint;

  /// No description provided for @monthExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses this month'**
  String get monthExpenses;

  /// No description provided for @monthIncome.
  ///
  /// In en, this message translates to:
  /// **'Income this month'**
  String get monthIncome;

  /// No description provided for @monthlyLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get monthlyLimit;

  /// No description provided for @navAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get navAccounts;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navDashboard;

  /// No description provided for @navReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get navReports;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navTransactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get navTransactions;

  /// No description provided for @needAccountFirst.
  ///
  /// In en, this message translates to:
  /// **'Add an account first'**
  String get needAccountFirst;

  /// No description provided for @net.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get net;

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month'**
  String get noExpenses;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @passwordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords don\'t match'**
  String get passwordMismatch;

  /// No description provided for @passwordRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get passwordRepeat;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least {count} characters'**
  String passwordTooShort(int count);

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyText.
  ///
  /// In en, this message translates to:
  /// **'Your financial data stays on your device.\n\n• Accounts, transactions, categories and budgets are stored only on this phone, in an encrypted database. The encryption key is kept in the iOS Keychain or Android Keystore.\n• The app has no accounts, no ads and no analytics. Your data is not sent to us or to third parties.\n• To convert currencies, the app downloads public exchange rates from frankfurter.dev. The request contains only currency codes, never your amounts or notes.\n• Backups and CSV files are created only when you ask, and you choose where to save them. Backups are encrypted with your password.\n• Deleting the app deletes all data on the phone. Keep a backup if you want to restore it later.\n\nQuestions: see the contact in the store listing.'**
  String get privacyText;

  /// No description provided for @ratesFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update rates. Check the internet connection.'**
  String get ratesFailed;

  /// No description provided for @ratesLastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {date}'**
  String ratesLastUpdated(String date);

  /// No description provided for @ratesNeverUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rates have not been downloaded yet'**
  String get ratesNeverUpdated;

  /// No description provided for @ratesNoForeignAccounts.
  ///
  /// In en, this message translates to:
  /// **'All accounts are in the main currency.'**
  String get ratesNoForeignAccounts;

  /// No description provided for @ratesNothingToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Nothing to update'**
  String get ratesNothingToUpdate;

  /// No description provided for @ratesSourceNote.
  ///
  /// In en, this message translates to:
  /// **'Rates: frankfurter.dev (central bank reference rates), downloaded once a day. A manual rate overrides the downloaded one for that day.'**
  String get ratesSourceNote;

  /// No description provided for @ratesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Rates updated'**
  String get ratesUpdated;

  /// No description provided for @receivedAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get receivedAmount;

  /// No description provided for @recurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring payments'**
  String get recurring;

  /// No description provided for @recurringAdd.
  ///
  /// In en, this message translates to:
  /// **'Add recurring payment'**
  String get recurringAdd;

  /// No description provided for @recurringCreated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recurring operation recorded} other{{count} recurring operations recorded}}'**
  String recurringCreated(int count);

  /// No description provided for @recurringDelete.
  ///
  /// In en, this message translates to:
  /// **'Stop this recurring payment?'**
  String get recurringDelete;

  /// No description provided for @recurringDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Operations already recorded stay.'**
  String get recurringDeleteHint;

  /// No description provided for @recurringEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit recurring payment'**
  String get recurringEdit;

  /// No description provided for @recurringEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recurring payments. Add rent, subscriptions or salary and they will be recorded automatically.'**
  String get recurringEmpty;

  /// No description provided for @recurringEnded.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get recurringEnded;

  /// No description provided for @recurringNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {date}'**
  String recurringNext(String date);

  /// No description provided for @recurringRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get recurringRepeat;

  /// No description provided for @recurringStart.
  ///
  /// In en, this message translates to:
  /// **'First payment'**
  String get recurringStart;

  /// No description provided for @recurringWillCreate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment will be recorded right away ({date})} other{{count} payments will be recorded right away, the first on {date}}}'**
  String recurringWillCreate(int count, String date);

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @repeatTransaction.
  ///
  /// In en, this message translates to:
  /// **'Repeat today'**
  String get repeatTransaction;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredField;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreBackup;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'All current data on this phone will be replaced with the backup.'**
  String get restoreConfirmBody;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace all data?'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreDone.
  ///
  /// In en, this message translates to:
  /// **'Data restored'**
  String get restoreDone;

  /// No description provided for @restoreInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'This is not a backup file or it is damaged'**
  String get restoreInvalidFile;

  /// No description provided for @restoreNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'The backup was made by a newer version. Update the app.'**
  String get restoreNewerVersion;

  /// No description provided for @restoreWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong password'**
  String get restoreWrongPassword;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Note, category, account or amount'**
  String get searchHint;

  /// No description provided for @searchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchNothing;

  /// No description provided for @searchTransactions.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTransactions;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsBaseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Main currency'**
  String get settingsBaseCurrency;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecurity;

  /// No description provided for @tapToSetManualRate.
  ///
  /// In en, this message translates to:
  /// **'Tap to set manually'**
  String get tapToSetManualRate;

  /// No description provided for @toAccount.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get toAccount;

  /// No description provided for @transactionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Operation deleted'**
  String get transactionDeleted;

  /// No description provided for @transactionsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get transactionsAdd;

  /// No description provided for @transactionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get transactionsEmpty;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get unarchive;

  /// No description provided for @uncategorized.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get uncategorized;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the currency for totals and reports, then add your first account: a card, cash or savings.'**
  String get welcomeBody;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get welcomeTitle;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
