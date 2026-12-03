import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:taskflow/data/app_database.dart';
import 'package:taskflow/models/app_user.dart';

/// Opens a fresh, empty in-memory SQLite database for one test.
///
/// The FFI factory runs real SQLite on the test machine, so tests use the
/// same schema and SQL as the app on a phone. The "no isolate" variant keeps
/// database calls compatible with widget tests.
Future<AppDatabase> openTestDatabase() {
  return AppDatabase.open(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
  );
}

Future<AppUser> insertTestUser(
  AppDatabase db, {
  String name = 'Jane Doe',
  String email = 'jane@example.com',
}) {
  return db.insertUser(
    name: name,
    email: email,
    passwordHash: 'hash',
    salt: 'salt',
    createdAt: DateTime(2026, 1, 1),
  );
}
