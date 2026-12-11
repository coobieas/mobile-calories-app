import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Provides the encryption key for the local database.
///
/// The key is generated once on first launch and kept only in the iOS
/// Keychain / Android Keystore. It is never written to files or logs.
abstract interface class DatabaseKeyStore {
  Future<String> getOrCreateKey();
}

class SecureDatabaseKeyStore implements DatabaseKeyStore {
  new([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _keyName = 'finance_app.db_key.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null && existing.isNotEmpty) return existing;
    final key = generateDatabaseKey();
    await _storage.write(key: _keyName, value: key);
    return key;
  }
}

/// 256 random bits from a cryptographically secure source, as 64 hex chars.
///
/// Hex keeps the value safe to embed in `PRAGMA key` without escaping.
String generateDatabaseKey() {
  final random = Random.secure();
  return List<String>.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
