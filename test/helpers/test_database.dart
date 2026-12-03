import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:finance_app/core/db/app_database.dart';

/// A fresh in-memory database with the seed data applied.
AppDatabase createTestDatabase() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      // Avoids pending-timer failures in widget tests.
      closeStreamsSynchronously: true,
    ),
  );
}
