// Renders store/preview screenshots with demo data:
//   flutter test screenshots_test --update-goldens
// Kept outside test/ so CI does not run it.
import 'dart:io';

import 'package:finance_app/app/app.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/budgets/data/budgets_repository.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/recurring/data/recurring_repository.dart';
import 'package:finance_app/features/security/data/device_authenticator.dart';
import 'package:finance_app/features/settings/data/settings_repository.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/fakes.dart';
import '../test/helpers/test_database.dart';

const _fonts = '/opt/flutter/bin/cache/artifacts/material_fonts';

Future<void> _loadFonts() async {
  Future<ByteData> f(String name) async =>
      ByteData.sublistView(await File('$_fonts/$name').readAsBytes());
  final roboto = FontLoader('Roboto')
    ..addFont(f('Roboto-Regular.ttf'))
    ..addFont(f('Roboto-Medium.ttf'))
    ..addFont(f('Roboto-Bold.ttf'));
  await roboto.load();
  await (FontLoader(
    'MaterialIcons',
  )..addFont(f('MaterialIcons-Regular.otf'))).load();
}

String cat(String key) => stableId('category:$key');

Future<void> seed(AppDatabase db) async {
  final accounts = AccountsRepository(db);
  final tx = TransactionsRepository(db);
  const uah = Currency.uah;
  final card = await accounts.create(
    name: 'Карта',
    type: AccountType.card,
    initialBalance: const Money(1850000, Currency.uah),
  );
  final cash = await accounts.create(
    name: 'Наличные',
    type: AccountType.cash,
    initialBalance: const Money(420000, Currency.uah),
  );
  final usd = await accounts.create(
    name: 'Сбережения',
    type: AccountType.savings,
    initialBalance: const Money(150000, Currency.usd),
  );
  final now = DateTime.now();
  DateTime day(int monthsAgo, int d, [int h = 12]) =>
      DateTime(now.year, now.month - monthsAgo, d, h);

  for (var m = 5; m >= 1; m--) {
    await tx.add(
      type: TransactionType.income,
      accountId: card,
      amount: Money(5200000 + m * 130000, uah),
      occurredAt: day(m, 5),
      categoryId: cat('salary'),
    );
    for (final (key, amount, d) in [
      ('food', 640000 + m * 23000, 7),
      ('housing', 380000, 10),
      ('cafe', 210000 + m * 17000, 14),
      ('transport', 120000, 18),
      ('entertainment', 150000 + m * 40000, 21),
    ]) {
      await tx.add(
        type: TransactionType.expense,
        accountId: card,
        amount: Money(amount, uah),
        occurredAt: day(m, d),
        categoryId: cat(key),
      );
    }
  }

  // This month.
  final d1 = now.day >= 2 ? now.day - 1 : 1;
  await tx.add(
    type: TransactionType.income,
    accountId: card,
    amount: const Money(5600000, uah),
    occurredAt: day(0, 1, 10),
    categoryId: cat('salary'),
  );
  for (final (key, acc, amount, d, h, note) in [
    ('housing', card, 412000, 1, 11, 'Коммуналка'),
    ('food', card, 186540, 1, 18, 'Сільпо'),
    ('transport', cash, 3000, d1, 8, null),
    ('cafe', card, 54000, d1, 13, 'Обед с коллегами'),
    ('food', cash, 42300, d1, 19, 'Рынок'),
    ('health', card, 89900, now.day, 10, 'Аптека'),
    ('entertainment', card, 32000, now.day, 20, 'Кино'),
    ('cafe', card, 12500, now.day, 9, 'Кофе'),
  ]) {
    await tx.add(
      type: TransactionType.expense,
      accountId: acc,
      amount: Money(amount, uah),
      occurredAt: day(0, d, h),
      categoryId: cat(key),
      note: note,
    );
  }
  await tx.addTransfer(
    fromAccountId: card,
    toAccountId: usd,
    sent: const Money(830000, uah),
    received: const Money(20000, Currency.usd),
    occurredAt: day(0, 1, 15),
  );

  final rates = ExchangeRatesRepository(db);
  for (var m = 6; m >= 0; m--) {
    await rates.setManualRate(
      base: 'USD',
      quote: 'UAH',
      day: DateTime.utc(now.year, now.month - m),
      rate: '41.50',
    );
  }

  await SettingsRepository(db).markBackupDone(nowUtc());

  final recurring = RecurringRepository(db);
  for (final (key, amount, days, note) in [
    ('communication', 25000, 2, 'Интернет'),
    ('entertainment', 19900, 5, 'Музыка'),
    ('housing', 1200000, 20, 'Аренда'),
  ]) {
    await recurring.create(
      type: TransactionType.expense,
      accountId: card,
      amount: Money(amount, uah),
      start: now.add(Duration(days: days)),
      frequency: RecurrenceFrequency.month,
      categoryId: cat(key),
      note: note,
    );
  }

  final budgets = BudgetsRepository(db);
  await budgets.create(
    limit: const Money(800000, uah),
    categoryId: cat('food'),
  );
  await budgets.create(
    limit: const Money(250000, uah),
    categoryId: cat('cafe'),
  );
  await budgets.create(
    limit: const Money(120000, uah),
    categoryId: cat('entertainment'),
  );
  await budgets.create(limit: const Money(3000000, uah));
}

void main() {
  late AppDatabase db;

  setUpAll(_loadFonts);
  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );

  for (final dark in [false, true]) {
    final suffix = dark ? '_dark' : '';
    testWidgets('screens$suffix', (tester) async {
      // Real shadows instead of the test-mode outlines.
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.localesTestValue = [const Locale('ru')];
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.runAsync(() => seed(db));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            httpClientProvider.overrideWithValue(offlineHttpClient()),
            deviceAuthenticatorProvider.overrideWithValue(FakeAuthenticator()),
          ],
          child: const FinanceApp(),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await settle(tester);

      Future<void> shot(String name) async {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await settle(tester);
        await expectLater(
          find.byType(FinanceApp),
          matchesGoldenFile('shots/$name$suffix.png'),
        );
      }

      await shot('1_dashboard');
      for (final (tab, name) in [
        ('Операции', '2_transactions'),
        ('Отчёты', '3_reports'),
        ('Счета', '4_accounts'),
      ]) {
        await tester.tap(find.text(tab).last);
        await shot(name);
      }
      if (dark) return;
      await tester.tap(find.text('Обзор').last);
      await settle(tester);
      await tester.tap(find.byKey(const Key('quickAdd')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('amountField')), '245,90');
      await tester.tap(find.text('Продукты'));
      await shot('5_new_expense');
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await tester.tap(find.text('Настройки').last);
      await settle(tester);
      await tester.tap(find.byKey(const Key('openRecurring')));
      await shot('6_recurring');
    });
  }
}
