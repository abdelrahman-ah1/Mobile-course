import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/app_user.dart';
import '../models/task.dart';

/// A user row together with the stored password hash and salt.
class UserAccount {
  const UserAccount({
    required this.user,
    required this.passwordHash,
    required this.salt,
  });

  final AppUser user;
  final String passwordHash;
  final String salt;
}

/// The app's local SQLite database, stored in a file on the device.
///
/// Schema:
///
/// * `users`: one row per account. `email` is unique.
/// * `tasks`: one row per task. `user_id` references `users.id`, so every
///   task belongs to exactly one user.
class AppDatabase {
  AppDatabase._(this._db);

  static const _fileName = 'taskflow.db';
  static const _schemaVersion = 1;

  final Database _db;

  /// Opens the database, creating the file and tables on first launch.
  ///
  /// Tests pass a different [factory] and an in-memory [path].
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    // On Android and iOS this is the native sqflite plugin.
    final dbFactory = factory ?? databaseFactorySqflitePlugin;
    final dbPath =
        path ?? p.join(await dbFactory.getDatabasesPath(), _fileName);
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        // SQLite only enforces foreign keys when this is switched on.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createTables,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        name          TEXT    NOT NULL,
        email         TEXT    NOT NULL UNIQUE,
        password_hash TEXT    NOT NULL,
        salt          TEXT    NOT NULL,
        created_at    TEXT    NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE tasks (
        id         TEXT    PRIMARY KEY,
        user_id    INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title      TEXT    NOT NULL,
        notes      TEXT    NOT NULL DEFAULT '',
        priority   TEXT    NOT NULL,
        due_date   TEXT,
        is_done    INTEGER NOT NULL DEFAULT 0,
        created_at TEXT    NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX idx_tasks_user_id ON tasks(user_id)');
  }

  Future<void> close() => _db.close();

  // ---------------------------------------------------------------- users

  /// Inserts a new user and returns it with its generated id.
  ///
  /// Throws a [DatabaseException] if the email is already registered.
  Future<AppUser> insertUser({
    required String name,
    required String email,
    required String passwordHash,
    required String salt,
    required DateTime createdAt,
  }) async {
    final id = await _db.insert('users', {
      'name': name,
      'email': email,
      'password_hash': passwordHash,
      'salt': salt,
      'created_at': createdAt.toIso8601String(),
    });
    return AppUser(id: id, name: name, email: email, createdAt: createdAt);
  }

  Future<AppUser?> findUserById(int id) async {
    final rows = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _userFromRow(rows.first);
  }

  Future<UserAccount?> findAccountByEmail(String email) async {
    final rows = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return UserAccount(
      user: _userFromRow(row),
      passwordHash: row['password_hash']! as String,
      salt: row['salt']! as String,
    );
  }

  // ---------------------------------------------------------------- tasks

  Future<List<Task>> tasksForUser(int userId) async {
    final rows = await _db.query(
      'tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at',
    );
    return rows.map(_taskFromRow).toList();
  }

  /// Inserts [task] for [userId], or updates it if it already exists.
  Future<void> saveTask(int userId, Task task) async {
    await _db.insert(
      'tasks',
      _taskToRow(userId, task),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTask(int userId, String taskId) async {
    await _db.delete(
      'tasks',
      where: 'id = ? AND user_id = ?',
      whereArgs: [taskId, userId],
    );
  }

  /// Deletes the user's completed tasks and returns how many were deleted.
  Future<int> deleteCompletedTasks(int userId) {
    return _db.delete(
      'tasks',
      where: 'user_id = ? AND is_done = 1',
      whereArgs: [userId],
    );
  }

  // -------------------------------------------------------------- mapping

  static AppUser _userFromRow(Map<String, Object?> row) {
    return AppUser(
      id: row['id']! as int,
      name: row['name']! as String,
      email: row['email']! as String,
      createdAt: DateTime.parse(row['created_at']! as String),
    );
  }

  static Map<String, Object?> _taskToRow(int userId, Task task) {
    return {
      'id': task.id,
      'user_id': userId,
      'title': task.title,
      'notes': task.notes,
      'priority': task.priority.name,
      'due_date': task.dueDate?.toIso8601String(),
      'is_done': task.isDone ? 1 : 0,
      'created_at': task.createdAt.toIso8601String(),
    };
  }

  static Task _taskFromRow(Map<String, Object?> row) {
    final dueDate = row['due_date'] as String?;
    return Task(
      id: row['id']! as String,
      title: row['title']! as String,
      notes: row['notes'] as String? ?? '',
      priority:
          TaskPriority.values.asNameMap()[row['priority']] ??
          TaskPriority.medium,
      dueDate: dueDate == null ? null : DateTime.parse(dueDate),
      isDone: row['is_done'] == 1,
      createdAt: DateTime.parse(row['created_at']! as String),
    );
  }
}
