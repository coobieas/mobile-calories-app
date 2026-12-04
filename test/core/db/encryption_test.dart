import 'dart:io';

import 'package:finance_app/core/db/connection.dart';
import 'package:finance_app/core/db/database_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late String path;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('finance_db_');
    path = '${dir.path}/test.db';
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('generates 256-bit hex keys', () {
    final a = generateDatabaseKey();
    final b = generateDatabaseKey();
    expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(a, isNot(b));
  });

  test('the bundled SQLite supports encryption', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(db.select('PRAGMA cipher'), isNotEmpty);
  });

  test('data is unreadable without the key', () {
    final key = generateDatabaseKey();
    final db = sqlite3.open(path);
    applyEncryptionKey(db, key);
    db
      ..execute('CREATE TABLE secrets (note TEXT)')
      ..execute("INSERT INTO secrets VALUES ('salary 100000')")
      ..close();

    // The plain text must not appear in the file.
    final bytes = File(path).readAsBytesSync();
    expect(String.fromCharCodes(bytes).contains('salary'), isFalse);

    // Opening without a key fails.
    final plain = sqlite3.open(path);
    addTearDown(plain.close);
    expect(
      () => plain.select('SELECT * FROM secrets'),
      throwsA(isA<SqliteException>()),
    );

    // A wrong key fails.
    final wrong = sqlite3.open(path);
    addTearDown(wrong.close);
    expect(
      () => applyEncryptionKey(wrong, generateDatabaseKey()),
      throwsA(isA<SqliteException>()),
    );

    // The right key works.
    final reopened = sqlite3.open(path);
    addTearDown(reopened.close);
    applyEncryptionKey(reopened, key);
    expect(
      reopened.select('SELECT note FROM secrets').single['note'],
      'salary 100000',
    );
  });

  test('rejects malformed keys before touching SQL', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    expect(() => applyEncryptionKey(db, "x'; DROP TABLE"), throwsArgumentError);
  });
}
