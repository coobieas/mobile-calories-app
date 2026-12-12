import 'package:finance_app/core/db/app_database.dart';
import 'package:finance_app/core/db/connection.dart';
import 'package:finance_app/core/db/database_key.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The single app database. Tests override it with an in-memory database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openEncryptedConnection(SecureDatabaseKeyStore()));
  ref.onDispose(db.close);
  return db;
});
