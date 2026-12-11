import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:finance_app/core/money/money.dart';
import 'package:finance_app/features/accounts/data/accounts_repository.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/rates/data/frankfurter_client.dart';
import 'package:finance_app/features/rates/data/rates_service.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';
import 'package:finance_app/features/transactions/data/transactions_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/test_database.dart';

void main() {
  group('FrankfurterClient', () {
    test('parses /v2/rates and skips the identity record', () async {
      late Uri requested;
      final client = FrankfurterClient(
        MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode([
              {
                'date': '2026-12-02',
                'base': 'UAH',
                'quote': 'UAH',
                'rate': 1.0,
              },
              {
                'date': '2026-12-02',
                'base': 'UAH',
                'quote': 'USD',
                'rate': 0.02409,
              },
              {
                'date': '2026-12-02',
                'base': 'UAH',
                'quote': 'EUR',
                'rate': 0.0229,
              },
            ]),
            200,
          );
        }),
      );
      final quotes = await client.latest('UAH', ['USD', 'EUR']);
      expect(requested.path, '/v2/rates');
      expect(requested.queryParameters, {'base': 'UAH', 'quotes': 'USD,EUR'});
      expect(quotes.map((q) => q.quote), ['USD', 'EUR']);
      expect(quotes.first.rate, '0.02409');
      expect(quotes.first.date, DateTime(2026, 12, 2));
    });

    test('range asks for weekly points', () async {
      late Uri requested;
      final client = FrankfurterClient(
        MockClient((request) async {
          requested = request.url;
          return http.Response('[]', 200);
        }),
      );
      await client.range(
        'UAH',
        ['USD'],
        DateTime(2026, 1, 5),
        DateTime(2026, 2),
      );
      expect(requested.queryParameters['from'], '2026-01-05');
      expect(requested.queryParameters['to'], '2026-02-01');
      expect(requested.queryParameters['group'], 'week');
    });

    test('throws on HTTP errors', () async {
      final client = FrankfurterClient(
        MockClient((_) async => http.Response('{"message":"x"}', 422)),
      );
      expect(
        client.latest('UAH', ['XXX']),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  group('RatesService', () {
    late AppDatabase db;
    late ExchangeRatesRepository rates;
    var calls = 0;

    setUp(() {
      db = createTestDatabase();
      rates = ExchangeRatesRepository(db);
      calls = 0;
    });
    tearDown(() => db.close());

    RatesService service(http.Client client, DateTime now) =>
        RatesService(db, rates, FrankfurterClient(client), clock: () => now);

    final okClient = MockClient((request) async {
      calls++;
      final date = request.url.queryParameters['from'] ?? '2026-12-02';
      return http.Response(
        jsonEncode([
          {'date': date, 'base': 'UAH', 'quote': 'USD', 'rate': 0.025},
        ]),
        200,
      );
    });

    test('downloads rates for account currencies and history', () async {
      await AccountsRepository(db).create(
        name: 'USD',
        type: AccountType.cash,
        initialBalance: const Money(0, Currency.usd),
      );
      final accountId = (await db.select(db.accounts).getSingle()).id;
      await TransactionsRepository(db).add(
        type: TransactionType.expense,
        accountId: accountId,
        amount: const Money(100, Currency.usd),
        occurredAt: DateTime(2026, 6),
      );

      final now = DateTime(2026, 12, 3, 10);
      final result = await service(okClient, now).refreshIfDue();
      expect(result, RatesRefreshResult.updated);
      expect(calls, 2, reason: 'latest + history');

      final converter = CurrencyConverter(await rates.watchAll().first);
      expect(converter.rate('USD', 'UAH', now), Decimal.parse('40'));

      // Second call within 20 hours does nothing.
      expect(
        await service(
          okClient,
          now.add(const Duration(hours: 2)),
        ).refreshIfDue(),
        RatesRefreshResult.notNeeded,
      );
      // Same rate downloaded again updates in place (deterministic ids).
      await service(okClient, now).refreshIfDue(force: true);
      final stored = await rates.watchAll().first;
      expect(
        stored.where((r) => r.date == DateTime.utc(2026, 12, 2)),
        hasLength(1),
      );
    });

    test('nothing to do when all accounts are in the main currency', () async {
      await AccountsRepository(db).create(
        name: 'Card',
        type: AccountType.card,
        initialBalance: const Money(0, Currency.uah),
      );
      expect(
        await service(okClient, DateTime(2026, 12, 3)).refreshIfDue(),
        RatesRefreshResult.notNeeded,
      );
      expect(calls, 0);
    });

    test('offline never throws', () async {
      await AccountsRepository(db).create(
        name: 'USD',
        type: AccountType.cash,
        initialBalance: const Money(0, Currency.usd),
      );
      final offline = MockClient(
        (_) async => throw http.ClientException('no network'),
      );
      expect(
        await service(offline, DateTime(2026, 12, 3)).refreshIfDue(),
        RatesRefreshResult.failed,
      );
    });

    test('manual rates are stored and can be removed', () async {
      await rates.setManualRate(
        base: 'USD',
        quote: 'UAH',
        day: DateTime(2026, 12, 3),
        rate: '42',
      );
      var all = await rates.watchAll().first;
      expect(all.single.source, RateSource.manual);
      await rates.deleteManualRate(all.single.id);
      all = await rates.watchAll().first;
      expect(all, isEmpty);
    });
  });
}
