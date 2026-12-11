import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/utils/ids.dart';
import 'package:finance_app/features/rates/data/frankfurter_client.dart';
import 'package:finance_app/features/rates/domain/currency_converter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final exchangeRatesRepositoryProvider = Provider<ExchangeRatesRepository>(
  (ref) => ExchangeRatesRepository(ref.watch(appDatabaseProvider)),
);

/// Live converter built from all stored rates.
final currencyConverterProvider = StreamProvider<CurrencyConverter>(
  (ref) => ref
      .watch(exchangeRatesRepositoryProvider)
      .watchAll()
      .map(CurrencyConverter.new),
);

class ExchangeRatesRepository {
  new(this._db);

  final AppDatabase _db;

  Stream<List<ExchangeRateRow>> watchAll() {
    return (_db.select(
      _db.exchangeRates,
    )..where((r) => r.deletedAt.isNull())).watch();
  }

  /// Stores downloaded rates; re-downloading the same day updates in place.
  Future<void> saveApiRates(Iterable<RateQuote> quotes) async {
    final now = nowUtc();
    await _db.batch((b) {
      for (final q in quotes) {
        b.insert(
          _db.exchangeRates,
          _companion(q.base, q.quote, q.date, q.rate, RateSource.api, now),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }

  /// Sets a manual rate (units of [quote] per one [base]) for [day].
  Future<void> setManualRate({
    required String base,
    required String quote,
    required DateTime day,
    required String rate,
  }) {
    return _db
        .into(_db.exchangeRates)
        .insert(
          _companion(base, quote, day, rate, RateSource.manual, nowUtc()),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<void> deleteManualRate(String id) {
    final now = nowUtc();
    return (_db.update(_db.exchangeRates)..where(
          (r) => r.id.equals(id) & r.source.equalsValue(RateSource.manual),
        ))
        .write(
          ExchangeRatesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
  }

  /// Earliest day with a downloaded rate, or `null`.
  Future<DateTime?> earliestApiDate() async {
    final min = _db.exchangeRates.date.min();
    final row =
        await (_db.selectOnly(_db.exchangeRates)
              ..addColumns([min])
              ..where(_db.exchangeRates.source.equalsValue(RateSource.api)))
            .getSingle();
    return row.read(min);
  }

  ExchangeRatesCompanion _companion(
    String base,
    String quote,
    DateTime day,
    String rate,
    RateSource source,
    DateTime now,
  ) {
    final utcDay = DateTime.utc(day.year, day.month, day.day);
    final key = utcDay.toIso8601String().substring(0, 10);
    return ExchangeRatesCompanion.insert(
      // Deterministic id: the same rate from two devices is one row.
      id: Value(stableId('rate:$base:$quote:$key:${source.name}')),
      base: base,
      quote: quote,
      rate: rate,
      date: utcDay,
      source: source,
      updatedAt: Value(now),
    );
  }
}
