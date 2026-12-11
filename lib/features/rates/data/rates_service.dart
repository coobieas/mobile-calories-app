import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/features/rates/data/exchange_rates_repository.dart';
import 'package:finance_app/features/rates/data/frankfurter_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final ratesServiceProvider = Provider<RatesService>(
  (ref) => RatesService(
    ref.watch(appDatabaseProvider),
    ref.watch(exchangeRatesRepositoryProvider),
    FrankfurterClient(ref.watch(httpClientProvider)),
  ),
);

enum RatesRefreshResult { updated, notNeeded, failed }

/// Downloads exchange rates once a day for the currencies the person uses.
class RatesService {
  new(this._db, this._rates, this._client, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final ExchangeRatesRepository _rates;
  final FrankfurterClient _client;
  final DateTime Function() _clock;

  static const _minInterval = Duration(hours: 20);
  static const _maxHistory = Duration(days: 730);

  /// Refreshes rates unless it was done recently. Never throws: the app must
  /// keep working offline.
  Future<RatesRefreshResult> refreshIfDue({bool force = false}) async {
    try {
      final settings = await (_db.select(
        _db.settings,
      )..where((s) => s.id.equals(localUserId))).getSingle();
      final last = settings.ratesUpdatedAt;
      final now = _clock();
      if (!force && last != null && now.difference(last) < _minInterval) {
        return RatesRefreshResult.notNeeded;
      }
      final base = settings.baseCurrency;
      final quotes = await _usedCurrencies()
        ..remove(base);
      if (quotes.isEmpty) return RatesRefreshResult.notNeeded;

      await _rates.saveApiRates(await _client.latest(base, quotes));

      // History for older operations, fetched once (weekly points).
      final firstOperation = await _firstOperationDate();
      final earliestRate = await _rates.earliestApiDate();
      if (firstOperation != null &&
          (earliestRate == null || firstOperation.isBefore(earliestRate))) {
        final from = firstOperation.isBefore(now.subtract(_maxHistory))
            ? now.subtract(_maxHistory)
            : firstOperation;
        await _rates.saveApiRates(await _client.range(base, quotes, from, now));
      }

      await (_db.update(_db.settings)..where((s) => s.id.equals(localUserId)))
          .write(SettingsCompanion(ratesUpdatedAt: Value(now.toUtc())));
      return RatesRefreshResult.updated;
    } on Object {
      // Offline or the service is down: keep the cached rates.
      return RatesRefreshResult.failed;
    }
  }

  Future<Set<String>> _usedCurrencies() async {
    final rows =
        await (_db.selectOnly(_db.accounts, distinct: true)
              ..addColumns([_db.accounts.currency])
              ..where(_db.accounts.deletedAt.isNull()))
            .get();
    return {for (final r in rows) r.read(_db.accounts.currency)!};
  }

  Future<DateTime?> _firstOperationDate() async {
    final min = _db.transactions.occurredAt.min();
    final row =
        await (_db.selectOnly(_db.transactions)
              ..addColumns([min])
              ..where(_db.transactions.deletedAt.isNull()))
            .getSingle();
    return row.read(min);
  }
}
