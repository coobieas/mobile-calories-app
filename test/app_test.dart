import 'package:finance_app/app/app.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, {
    Locale locale = const Locale('ru'),
  }) async {
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const FinanceApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts on the dashboard and switches tabs', (tester) async {
    await pumpApp(tester);
    expect(find.text('Общий баланс'), findsOneWidget);

    await tester.tap(find.text('Счета'));
    await tester.pumpAndSettle();
    expect(find.text('Счетов пока нет. Добавьте первый.'), findsOneWidget);

    await tester.tap(find.text('Настройки'));
    await tester.pumpAndSettle();
    expect(find.text('UAH'), findsOneWidget);
  });

  testWidgets('adds an account and shows its balance', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add account'));
    await tester.pumpAndSettle();

    // Validation blocks an empty name.
    await tester.tap(find.byKey(const Key('saveAccount')));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('accountName')), 'Wallet');
    await tester.enterText(find.byKey(const Key('accountBalance')), '1250.5');
    await tester.tap(find.byKey(const Key('saveAccount')));
    await tester.pumpAndSettle();

    expect(find.text('Wallet'), findsOneWidget);
    expect(find.textContaining('1,250.50'), findsOneWidget);
  });
}
