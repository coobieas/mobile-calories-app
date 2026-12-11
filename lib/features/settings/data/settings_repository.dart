import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/db/tables.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(appDatabaseProvider)),
);

final settingsProvider = StreamProvider<SettingsRow>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

/// The person's main currency; UAH until settings load.
final baseCurrencyProvider = Provider<Currency>((ref) {
  final code = ref.watch(settingsProvider).value?.baseCurrency;
  return code != null && Currency.isSupported(code)
      ? Currency.of(code)
      : Currency.uah;
});

class SettingsRepository {
  new(this._db);

  final AppDatabase _db;

  Stream<SettingsRow> watch() => _query().watchSingle();

  Future<SettingsRow> get() => _query().getSingle();

  Future<void> setBaseCurrency(Currency currency) =>
      _write(SettingsCompanion(baseCurrency: Value(currency.code)));

  Future<void> setLockEnabled({required bool enabled}) =>
      _write(SettingsCompanion(pinEnabled: Value(enabled)));

  Future<void> setLockTimeout(Duration timeout) =>
      _write(SettingsCompanion(lockTimeoutSeconds: Value(timeout.inSeconds)));

  /// `null` follows the device language.
  Future<void> setLocale(String? languageCode) =>
      _write(SettingsCompanion(locale: Value(languageCode)));

  Future<void> markBackupDone(DateTime at) =>
      _write(SettingsCompanion(lastBackupAt: Value(at.toUtc())));

  SimpleSelectStatement<$SettingsTable, SettingsRow> _query() =>
      _db.select(_db.settings)..where((s) => s.id.equals(localUserId));

  Future<void> _write(SettingsCompanion changes) {
    return (_db.update(_db.settings)..where((s) => s.id.equals(localUserId)))
        .write(changes.copyWith(updatedAt: Value(nowUtc())));
  }
}
