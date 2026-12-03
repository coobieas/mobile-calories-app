import 'dart:convert';
import 'dart:io' show gzip;

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart';
import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/database_provider.dart';
import 'package:finance_app/core/money/currency.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(appDatabaseProvider)),
);

/// File extension of encrypted backups.
const backupExtension = 'finbackup';

enum BackupError {
  /// Not a .finbackup file, or a damaged one.
  invalidFile,

  /// The password does not decrypt the file (or the file was altered).
  wrongPassword,

  /// Made by a newer app version; update the app first.
  newerVersion,
}

class BackupException implements Exception {
  const new(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupException(${error.name})';
}

/// Encrypted backup and restore of the whole database.
///
/// File format (`.finbackup`, JSON):
/// ```json
/// {"format": "finbackup", "version": 1,
///  "kdf": {"algorithm": "PBKDF2-HMAC-SHA256", "iterations": 600000,
///          "salt": "<base64>"},
///  "cipher": "AES-256-GCM", "nonce": "<base64>", "mac": "<base64>",
///  "ciphertext": "<base64>"}
/// ```
/// The ciphertext is gzip-compressed JSON:
/// `{"schemaVersion": 1, "createdAt": "...", "tables": {"accounts": [...]}}`
/// with raw SQL column values, so it does not depend on Dart class shapes.
class BackupService {
  new(this._db, {this.iterations = 600000});

  final AppDatabase _db;

  /// PBKDF2 rounds (OWASP 2023 recommendation for HMAC-SHA256). Tests lower
  /// it for speed; files store their own count, so it can grow later.
  final int iterations;

  static const _format = 'finbackup';
  static const _fileVersion = 1;
  static const _maxIterations = 10000000;
  static final _cipher = AesGcm.with256bits();

  /// Tables in an order that satisfies foreign keys on insert.
  List<TableInfo<Table, Object?>> get _tables => [
    _db.settings,
    _db.categories,
    _db.accounts,
    _db.recurringRules,
    _db.transactions,
    _db.budgets,
    _db.exchangeRates,
  ];

  /// Builds an encrypted backup of every table.
  Future<Uint8List> create(String password) async {
    if (password.isEmpty) throw ArgumentError('Password must not be empty');
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _tables) {
      final rows = await _db
          .customSelect('SELECT * FROM "${table.actualTableName}"')
          .get();
      tables[table.actualTableName] = [for (final r in rows) r.data];
    }
    final payload = utf8.encode(
      jsonEncode({
        'schemaVersion': _db.schemaVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'tables': tables,
      }),
    );

    final salt = _random(16);
    final key = await _deriveKey(password, salt, iterations);
    final box = await _cipher.encrypt(gzip.encode(payload), secretKey: key);
    final file = {
      'format': _format,
      'version': _fileVersion,
      'kdf': {
        'algorithm': 'PBKDF2-HMAC-SHA256',
        'iterations': iterations,
        'salt': base64Encode(salt),
      },
      'cipher': 'AES-256-GCM',
      'nonce': base64Encode(box.nonce),
      'mac': base64Encode(box.mac.bytes),
      'ciphertext': base64Encode(box.cipherText),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(file)));
  }

  /// Replaces all data with the contents of [bytes].
  ///
  /// Throws [BackupException]. Nothing changes unless the whole file decrypts
  /// and imports successfully (single transaction).
  Future<void> restore(Uint8List bytes, String password) async {
    final data = await _decrypt(bytes, password);
    final schemaVersion = data['schemaVersion'];
    final tables = data['tables'];
    if (schemaVersion is! int || tables is! Map) {
      throw const BackupException(BackupError.invalidFile);
    }
    if (schemaVersion > _db.schemaVersion) {
      throw const BackupException(BackupError.newerVersion);
    }
    // Older schema versions get converted here once migrations exist.
    _validateCurrencies(tables);

    try {
      await _import(tables);
    } on BackupException {
      rethrow;
    } on Object {
      // Broken references or constraint violations: the transaction rolled
      // back, so the current data is untouched.
      throw const BackupException(BackupError.invalidFile);
    }
    // Streams of tables restored above refresh via `updates`; make sure every
    // table notifies listeners even if it was empty in the backup.
    _db.notifyUpdates({
      for (final t in _tables) TableUpdate.onTable(t, kind: UpdateKind.insert),
    });
  }

  /// Every currency code must be one the app knows; otherwise screens could
  /// not format amounts.
  void _validateCurrencies(Map<Object?, Object?> tables) {
    const currencyColumns = {
      'accounts': ['currency'],
      'transactions': ['currency'],
      'budgets': ['currency'],
      'recurring_rules': ['currency'],
      'settings': ['base_currency'],
    };
    for (final MapEntry(key: table, value: columns)
        in currencyColumns.entries) {
      final rows = tables[table];
      if (rows is! List) continue;
      for (final row in rows) {
        if (row is! Map) throw const BackupException(BackupError.invalidFile);
        for (final column in columns) {
          final code = row[column];
          if (code is! String || !Currency.isSupported(code)) {
            throw const BackupException(BackupError.invalidFile);
          }
        }
      }
    }
  }

  Future<void> _import(Map<Object?, Object?> tables) async {
    await _db.transaction(() async {
      await _db.customStatement('PRAGMA defer_foreign_keys = ON');
      for (final table in _tables.reversed) {
        await _db.customStatement('DELETE FROM "${table.actualTableName}"');
      }
      for (final table in _tables) {
        final rows = tables[table.actualTableName];
        if (rows == null) continue;
        if (rows is! List) throw const BackupException(BackupError.invalidFile);
        final known = {for (final c in table.$columns) c.name};
        for (final row in rows) {
          if (row is! Map) throw const BackupException(BackupError.invalidFile);
          // Only known columns: a crafted file cannot inject SQL identifiers.
          final columns = [
            for (final k in row.keys)
              if (known.contains(k)) k as String,
          ];
          if (columns.isEmpty) continue;
          final placeholders = List.filled(columns.length, '?').join(', ');
          await _db.customInsert(
            'INSERT INTO "${table.actualTableName}" '
            '(${columns.map((c) => '"$c"').join(', ')}) '
            'VALUES ($placeholders)',
            variables: [for (final c in columns) _variable(row[c])],
            updates: {table},
          );
        }
      }
    });
  }

  Future<Map<String, Object?>> _decrypt(
    Uint8List bytes,
    String password,
  ) async {
    Map<String, Object?> file;
    List<int> salt;
    List<int> nonce;
    List<int> mac;
    List<int> cipherText;
    int rounds;
    try {
      file = (jsonDecode(utf8.decode(bytes)) as Map).cast<String, Object?>();
      if (file['format'] != _format || file['version'] != _fileVersion) {
        throw const FormatException();
      }
      final kdf = (file['kdf']! as Map).cast<String, Object?>();
      rounds = kdf['iterations']! as int;
      if (rounds < 1 || rounds > _maxIterations) throw const FormatException();
      salt = base64Decode(kdf['salt']! as String);
      nonce = base64Decode(file['nonce']! as String);
      mac = base64Decode(file['mac']! as String);
      cipherText = base64Decode(file['ciphertext']! as String);
    } on Object {
      throw const BackupException(BackupError.invalidFile);
    }

    final key = await _deriveKey(password, salt, rounds);
    List<int> clear;
    try {
      clear = await _cipher.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
    } on SecretBoxAuthenticationError {
      throw const BackupException(BackupError.wrongPassword);
    }
    try {
      return (jsonDecode(utf8.decode(gzip.decode(clear))) as Map)
          .cast<String, Object?>();
    } on Object {
      throw const BackupException(BackupError.invalidFile);
    }
  }

  static Future<SecretKey> _deriveKey(
    String password,
    List<int> salt,
    int rounds,
  ) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: rounds,
      bits: 256,
    ).deriveKeyFromPassword(password: password, nonce: salt);
  }

  static List<int> _random(int length) =>
      SecretKeyData.random(length: length).bytes;

  static Variable<Object> _variable(Object? value) => switch (value) {
    null => const Variable(null),
    final int v => Variable<int>(v),
    final double v => Variable<double>(v),
    final String v => Variable<String>(v),
    final bool v => Variable<bool>(v),
    _ => throw const BackupException(BackupError.invalidFile),
  };
}
