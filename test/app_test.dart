import 'package:finance_app/app/app.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/categories/data/categories_repository.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/recurring/data/recurring_repository.dart';
import 'package:finance_app/features/security/data/device_authenticator.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fakes.dart';
import 'helpers/test_database.dart';

/// pumpAndSettle with a short timeout so a never-ending animation fails fast.
Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 10),
);

/// Runs real database work outside the fake-async test zone.
Future<T> real<T>(WidgetTester tester, Future<T> Function() body) async =>
    (await tester.runAsync(body)) as T;

void main() {
  late AppDatabase db;
  late FakeAuthenticator auth;

  setUp(() {
    db = createTestDatabase();
    auth = FakeAuthenticator();
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('ru'),
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          httpClientProvider.overrideWithValue(offlineHttpClient()),
          deviceAuthenticatorProvider.overrideWithValue(auth),
        ],
        child: const FinanceApp(),
      ),
    );
    await settle(tester);
  }

  Future<String> createAccount(
    WidgetTester tester,
    String name,
    Currency currency,
    int initial,
  ) {
    return real(
      tester,
      () => AccountsRepository(db).create(
        name: name,
        type: AccountType.card,
        initialBalance: Money(initial, currency),
      ),
    );
  }

  testWidgets('starts on the dashboard and switches tabs', (tester) async {
    await pumpApp(tester);
    expect(find.text('Добро пожаловать!'), findsOneWidget);

    await tester.tap(find.text('Счета'));
    await settle(tester);
    expect(find.text('Добавить счёт'), findsOneWidget);

    await tester.tap(find.text('Отчёты'));
    await settle(tester);
    expect(find.text('В этом месяце расходов нет'), findsOneWidget);

    await tester.tap(find.text('Настройки'));
    await settle(tester);
    expect(find.text('Основная валюта'), findsOneWidget);
  });

  testWidgets('adds an account and shows its balance', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Accounts'));
    await settle(tester);

    await tester.tap(find.text('Add account'));
    await settle(tester);

    await tester.tap(find.byKey(const Key('saveAccount')));
    await settle(tester);
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('accountName')), 'Wallet');
    await tester.enterText(find.byKey(const Key('accountBalance')), '1250.5');
    await tester.tap(find.byKey(const Key('saveAccount')));
    await settle(tester);

    expect(find.text('Wallet'), findsOneWidget);
    expect(find.textContaining('1,250.50'), findsOneWidget);
  });

  testWidgets('records an expense from the dashboard', (tester) async {
    await createAccount(tester, 'Card', Currency.uah, 100000);
    await pumpApp(tester, locale: const Locale('en'));
    expect(find.textContaining('1,000.00'), findsWidgets);

    await tester.tap(find.byKey(const Key('quickAdd')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amountField')), '250');
    await tester.tap(find.text('Groceries'));
    await tester.enterText(find.byKey(const Key('noteField')), 'Weekly shop');
    await tester.tap(find.byKey(const Key('saveTransaction')));
    await settle(tester);

    // Back on the dashboard: balance and recent list updated.
    expect(find.textContaining('750.00'), findsWidgets);
    expect(find.textContaining('Weekly shop'), findsOneWidget);

    // Edit it from the list.
    await tester.tap(find.textContaining('Weekly shop'));
    await settle(tester);
    expect(find.text('Edit transaction'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amountField')), '300');
    await tester.tap(find.byKey(const Key('saveTransaction')));
    await settle(tester);
    expect(find.textContaining('700.00'), findsWidgets);

    // Delete it.
    await tester.tap(find.textContaining('Weekly shop'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('deleteTransaction')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirmAction')));
    await settle(tester);
    expect(find.textContaining('Weekly shop'), findsNothing);
    expect(find.textContaining('1,000.00'), findsWidgets);
  });

  testWidgets('cross-currency transfer asks for the received amount', (
    tester,
  ) async {
    await createAccount(tester, 'Card', Currency.uah, 100000);
    await createAccount(tester, 'Cash', Currency.usd, 0);
    await pumpApp(tester, locale: const Locale('en'));

    await tester.tap(find.byKey(const Key('quickAdd')));
    await settle(tester);
    await tester.tap(find.text('Transfer'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('amountField')), '410');
    await tester.tap(find.byKey(const Key('toAccountField')));
    await settle(tester);
    await tester.tap(find.text('Cash · USD').last);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('receivedField')), '10');
    await tester.tap(find.byKey(const Key('saveTransaction')));
    await settle(tester);

    final balances = {
      for (final a in await real(
        tester,
        () => AccountsRepository(db).watchAllWithBalance().first,
      ))
        a.account.name: a.balance,
    };
    expect(balances['Card'], const Money(59000, Currency.uah));
    expect(balances['Cash'], const Money(1000, Currency.usd));
    expect(find.text('Card → Cash'), findsOneWidget);
  });

  testWidgets('app lock blocks content until unlocked', (tester) async {
    await real(
      tester,
      () => SettingsRepository(db).setLockEnabled(enabled: true),
    );
    auth.succeed = false;
    await pumpApp(tester, locale: const Locale('en'));
    expect(find.text('Finances are locked'), findsOneWidget);
    expect(auth.calls, 1);

    auth.succeed = true;
    await tester.tap(find.byKey(const Key('unlockButton')));
    await settle(tester);
    expect(find.text('Finances are locked'), findsNothing);
    expect(find.text('Total balance'), findsNothing); // no accounts yet
    expect(find.text('Overview'), findsOneWidget);
  });

  testWidgets('turning the lock on requires device authentication', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);

    auth.supported = false;
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(
      (await real(tester, () => SettingsRepository(db).get())).pinEnabled,
      isFalse,
    );

    auth.supported = true;
    await tester.tap(find.byKey(const Key('lockSwitch')));
    await settle(tester);
    expect(
      (await real(tester, () => SettingsRepository(db).get())).pinEnabled,
      isTrue,
    );
    expect(find.text('Lock after'), findsOneWidget);
  });

  testWidgets('budget shows progress for the month', (tester) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    await real(
      tester,
      () => TransactionsRepository(db).add(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(85000, Currency.uah),
        occurredAt: DateTime.now(),
      ),
    );
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('Budgets'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addBudget')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('budgetAmount')), '1000');
    await tester.tap(find.byKey(const Key('saveBudget')));
    await settle(tester);
    expect(find.text('All expenses'), findsOneWidget);
    expect(find.textContaining('150.00'), findsOneWidget); // left
  });

  testWidgets('dashboard reminds to back up', (tester) async {
    await createAccount(tester, 'Card', Currency.uah, 0);
    await pumpApp(tester, locale: const Locale('en'));
    expect(find.byKey(const Key('backupReminder')), findsOneWidget);
    await real(
      tester,
      () => SettingsRepository(db).markBackupDone(DateTime.now()),
    );
    await settle(tester);
    expect(find.byKey(const Key('backupReminder')), findsNothing);
  });

  testWidgets('language can be chosen in settings', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('System'));
    await settle(tester);
    await tester.tap(find.text('Русский').last);
    await settle(tester);
    expect(find.text('Язык'), findsOneWidget);
    expect(
      (await real(tester, () => SettingsRepository(db).get())).locale,
      'ru',
    );

    await tester.tap(find.text('Русский'));
    await settle(tester);
    await tester.tap(find.text('Как в системе').last);
    await settle(tester);
    expect(find.text('Language'), findsOneWidget);
  });

  testWidgets('searches operations of the month', (tester) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    final cash = await createAccount(tester, 'Cash', Currency.uah, 0);
    final repo = TransactionsRepository(db);
    final now = DateTime.now();
    await real(tester, () async {
      await repo.add(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(12050, Currency.uah),
        occurredAt: now,
        categoryId: stableId('category:cafe'),
        note: 'Lunch',
      );
      await repo.add(
        type: TransactionType.expense,
        accountId: cash,
        amount: const Money(4000, Currency.uah),
        occurredAt: now,
        categoryId: stableId('category:transport'),
      );
    });
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Transactions').last);
    await settle(tester);
    expect(find.text('Transport'), findsOneWidget);

    await tester.tap(find.byKey(const Key('openSearch')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('searchField')), 'lunch');
    await settle(tester);
    expect(find.text('Cafes & restaurants'), findsOneWidget);
    expect(find.text('Transport'), findsNothing);

    await tester.enterText(find.byKey(const Key('searchField')), '40');
    await settle(tester);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('Cafes & restaurants'), findsNothing);

    await tester.enterText(find.byKey(const Key('searchField')), 'zzz');
    await settle(tester);
    expect(find.text('Nothing found'), findsOneWidget);

    await tester.tap(find.byKey(const Key('closeSearch')));
    await settle(tester);
    expect(find.text('Transport'), findsOneWidget);
    expect(find.text('Cafes & restaurants'), findsOneWidget);
  });

  testWidgets('editing a translated system category keeps it translated', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('Categories'));
    await settle(tester);

    await tester.tap(find.text('Groceries'));
    await settle(tester);
    expect(find.text('Edit category'), findsOneWidget);
    // Only the colour changes; the name field shows the English name.
    await tester.tap(find.bySemanticsLabel('Colour 2'));
    await tester.tap(find.byKey(const Key('saveCategory')));
    await settle(tester);

    final food = await real(
      tester,
      () => CategoriesRepository(db).watchEverything().first,
    ).then((all) => all.firstWhere((c) => c.id == stableId('category:food')));
    expect(food.name, 'Продукты');
    expect(find.text('Groceries'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addCategory')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('categoryName')), 'Pets');
    await tester.tap(find.byKey(const Key('saveCategory')));
    await settle(tester);
    expect(find.text('Pets'), findsOneWidget);
  });

  testWidgets('sets a manual exchange rate', (tester) async {
    await createAccount(tester, 'Card', Currency.uah, 0);
    await createAccount(tester, 'Dollars', Currency.usd, 0);
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('Exchange rates'));
    await settle(tester);
    expect(find.text('1 USD'), findsOneWidget);

    await tester.tap(find.text('1 USD'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('manualRate')), '0');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Manual rate for today'), findsOneWidget); // still open

    await tester.enterText(find.byKey(const Key('manualRate')), '41,5');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('41.5000 UAH'), findsOneWidget);
    final rows = await real(tester, () => db.select(db.exchangeRates).get());
    expect(rows.single.rate, '41.5');
  });

  testWidgets('recurring payment is recorded and listed', (tester) async {
    await createAccount(tester, 'Card', Currency.uah, 0);
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('openRecurring')));
    await settle(tester);
    expect(find.textContaining('No recurring payments'), findsOneWidget);

    await tester.tap(find.byKey(const Key('addRecurring')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('saveRecurring')));
    await settle(tester);
    expect(find.text('Enter a valid amount'), findsOneWidget);

    // Starting today records the first payment right away.
    expect(
      find.textContaining('1 payment will be recorded right away'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('recurringAmount')), '199');
    await tester.enterText(find.byKey(const Key('recurringNote')), 'Music');
    await tester.dragUntilVisible(
      find.text('Entertainment'),
      find.byKey(const Key('recurringForm')),
      const Offset(0, -200),
    );
    await tester.tap(find.text('Entertainment'));
    await tester.tap(find.byKey(const Key('saveRecurring')));
    await settle(tester);
    // Writes run on the real clock; wait for them and the list to refresh.
    await real(
      tester,
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await settle(tester);

    expect(find.text('Music'), findsOneWidget);
    expect(find.textContaining('Every month'), findsOneWidget);

    // Editing shows the next date, after the payment already recorded.
    await tester.tap(find.text('Music'));
    await settle(tester);
    await real(
      tester,
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await settle(tester);
    expect(find.textContaining('Next: '), findsOneWidget);
    expect(find.textContaining('right away'), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    final rows = await real(tester, () => db.select(db.transactions).get());
    expect(rows.single.amountMinor, 19900);
    expect(rows.single.recurringRuleId, isNotNull);
  });

  testWidgets('corrects an account balance and archives it', (tester) async {
    await createAccount(tester, 'Wallet', Currency.uah, 100000);
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Accounts'));
    await settle(tester);

    await tester.tap(find.text('Wallet'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('adjustBalance')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('balanceField')), '750,25');
    await tester.tap(find.byKey(const Key('saveBalance')));
    await settle(tester);
    expect(find.textContaining('750.25'), findsOneWidget);

    await tester.tap(find.text('Wallet'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('archiveAccount')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirmAction')));
    await settle(tester);
    expect(find.text('Archived (1)'), findsOneWidget);

    await tester.tap(find.text('Archived (1)'));
    await settle(tester);
    await tester.tap(find.text('Restore'));
    await settle(tester);
    expect(find.text('Archived (1)'), findsNothing);
    expect(find.textContaining('750.25'), findsOneWidget);
  });

  testWidgets('dashboard shows payments due this week', (tester) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    final soon = DateTime.now().add(const Duration(days: 3));
    await real(
      tester,
      () => RecurringRepository(db).create(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(29900, Currency.uah),
        start: soon,
        frequency: RecurrenceFrequency.month,
        note: 'Gym',
      ),
    );
    await pumpApp(tester, locale: const Locale('en'));
    await real(
      tester,
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await settle(tester);
    expect(find.byKey(const Key('upcomingPayments')), findsOneWidget);
    expect(find.text('Gym'), findsOneWidget);
  });

  testWidgets('first launch picks the main currency', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    expect(find.byKey(const Key('welcome')), findsOneWidget);
    await tester.tap(find.byKey(const Key('welcomeCurrency')));
    await settle(tester);
    await tester.tap(find.text('USD').last);
    await settle(tester);
    expect(
      (await real(tester, () => SettingsRepository(db).get())).baseCurrency,
      'USD',
    );
    await tester.tap(find.byKey(const Key('welcomeAddAccount')));
    await settle(tester);
    expect(find.byKey(const Key('accountName')), findsOneWidget);
  });

  testWidgets('opens operations of an account and of a report category', (
    tester,
  ) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    final cash = await createAccount(tester, 'Cash', Currency.uah, 0);
    final repo = TransactionsRepository(db);
    final cats = CategoriesRepository(db);
    final now = DateTime.now();
    await real(tester, () async {
      final coffee = await cats.create(
        name: 'Coffee',
        kind: CategoryKind.expense,
        parentId: stableId('category:cafe'),
      );
      await repo.add(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(5000, Currency.uah),
        occurredAt: now,
        categoryId: coffee,
        note: 'Latte',
      );
      await repo.add(
        type: TransactionType.expense,
        accountId: cash,
        amount: const Money(7000, Currency.uah),
        occurredAt: now,
        categoryId: stableId('category:transport'),
        note: 'Bus',
      );
      await repo.addTransfer(
        fromAccountId: cash,
        toAccountId: card,
        sent: const Money(1000, Currency.uah),
        occurredAt: now,
      );
    });
    await pumpApp(tester, locale: const Locale('en'));

    await tester.tap(find.text('Accounts'));
    await settle(tester);
    await tester.tap(find.text('Card'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('accountOperations')));
    await settle(tester);
    expect(find.text('Latte'), findsNothing); // note is in the subtitle
    expect(find.textContaining('Latte'), findsOneWidget);
    expect(find.textContaining('Bus'), findsNothing);
    expect(find.text('Cash → Card'), findsOneWidget); // incoming transfer
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.text('Reports'));
    await settle(tester);
    // The parent category sums its subcategory and opens both.
    await tester.tap(find.text('Cafes & restaurants'));
    await settle(tester);
    expect(find.textContaining('Latte'), findsOneWidget);
    expect(find.textContaining('Bus'), findsNothing);
  });

  testWidgets('repeats an operation today', (tester) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    await real(
      tester,
      () => TransactionsRepository(db).add(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(4500, Currency.uah),
        occurredAt: DateTime.now().subtract(const Duration(days: 40)),
        categoryId: stableId('category:cafe'),
        note: 'Coffee beans',
      ),
    );
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.textContaining('Coffee beans'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('copyTransaction')));
    await settle(tester);
    expect(find.text('Add transaction'), findsOneWidget);
    await tester.tap(find.byKey(const Key('saveTransaction')));
    await settle(tester);

    final rows = await real(tester, () => db.select(db.transactions).get());
    expect(rows, hasLength(2));
    final copy = rows.firstWhere(
      (t) => DateTime.now().difference(t.occurredAt).inDays < 1,
    );
    expect(copy.amountMinor, 4500);
    expect(copy.note, 'Coffee beans');
    expect(copy.categoryId, stableId('category:cafe'));
  });

  testWidgets('an operation of a deleted account can only be deleted', (
    tester,
  ) async {
    final old = await createAccount(tester, 'Old', Currency.uah, 0);
    await createAccount(tester, 'New', Currency.uah, 0);
    await real(tester, () async {
      await TransactionsRepository(db).add(
        type: TransactionType.expense,
        accountId: old,
        amount: const Money(100, Currency.uah),
        occurredAt: DateTime.now(),
        note: 'Legacy',
      );
      await AccountsRepository(db).delete(old);
    });
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.textContaining('Legacy'));
    await settle(tester);
    expect(find.textContaining('deleted account'), findsOneWidget);
    expect(find.byKey(const Key('saveTransaction')), findsNothing);
    expect(find.byKey(const Key('deleteTransaction')), findsOneWidget);
  });

  testWidgets('swipe deletes an operation with undo', (tester) async {
    final card = await createAccount(tester, 'Card', Currency.uah, 0);
    await real(
      tester,
      () => TransactionsRepository(db).add(
        type: TransactionType.expense,
        accountId: card,
        amount: const Money(4200, Currency.uah),
        occurredAt: DateTime.now(),
        note: 'Snack',
      ),
    );
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Transactions').last);
    await settle(tester);

    await tester.drag(find.textContaining('Snack'), const Offset(-600, 0));
    await settle(tester);
    expect(find.text('Operation deleted'), findsOneWidget);
    expect(find.textContaining('Snack'), findsNothing);

    await tester.tap(find.byKey(const Key('undoDelete')));
    await settle(tester);
    expect(find.textContaining('Snack'), findsOneWidget);
  });
}
