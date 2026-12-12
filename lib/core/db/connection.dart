import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:finance_app/core/db/database_key.dart';
import 'package:sqlite3/common.dart';

/// File name of the encrypted database in the app documents directory.
const databaseName = 'finance';

/// Opens the on-device database encrypted with a key from [keyStore].
///
/// The native library is SQLite3 Multiple Ciphers (see `hooks.user_defines`
/// in `pubspec.yaml`), so `PRAGMA key` encrypts the whole file.
QueryExecutor openEncryptedConnection(DatabaseKeyStore keyStore) {
  return LazyDatabase(() async {
    final key = await keyStore.getOrCreateKey();
    return driftDatabase(
      name: databaseName,
      native: DriftNativeOptions(
        shareAcrossIsolates: true,
        setup: (db) => applyEncryptionKey(db, key),
      ),
    );
  });
}

/// Unlocks [db] with [hexKey] and fails fast if encryption is unavailable.
///
/// Must run before any other statement on the connection.
void applyEncryptionKey(CommonDatabase db, String hexKey) {
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(hexKey)) {
    throw ArgumentError('Database key must be 64 lowercase hex characters');
  }
  // `PRAGMA cipher` only exists in SQLite3 Multiple Ciphers. Without it the
  // key pragma is silently ignored and data would be stored in plain text.
  final cipher = db.select('PRAGMA cipher');
  if (cipher.isEmpty) {
    throw StateError(
      'SQLite was built without encryption. Check hooks.user_defines.sqlite3 '
      'in pubspec.yaml.',
    );
  }
  db
    ..execute("PRAGMA key = '$hexKey'")
    // Reading the schema verifies the key: a wrong key throws here.
    ..select('SELECT count(*) FROM sqlite_master');
}
