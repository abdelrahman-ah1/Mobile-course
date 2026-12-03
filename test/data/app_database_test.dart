import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:taskflow/data/app_database.dart';
import 'package:taskflow/models/task.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async => db = await openTestDatabase());
  tearDown(() => db.close());

  test('inserts users with generated ids and finds them again', () async {
    final jane = await insertTestUser(db);
    final sam = await insertTestUser(db, name: 'Sam', email: 'sam@example.com');

    expect(sam.id, isNot(jane.id));
    expect((await db.findUserById(jane.id))!.email, 'jane@example.com');
    final account = await db.findAccountByEmail('sam@example.com');
    expect(account!.user.name, 'Sam');
    expect(account.passwordHash, 'hash');
    expect(await db.findAccountByEmail('nobody@example.com'), isNull);
  });

  test('emails must be unique', () async {
    await insertTestUser(db);

    expect(
      () => insertTestUser(db, name: 'Copy'),
      throwsA(
        isA<DatabaseException>().having(
          (e) => e.isUniqueConstraintError(),
          'isUniqueConstraintError',
          isTrue,
        ),
      ),
    );
  });

  test('saves, updates and deletes tasks with all their fields', () async {
    final user = await insertTestUser(db);
    final task = Task.create(
      title: 'Write report',
      notes: 'Two pages',
      priority: TaskPriority.high,
      dueDate: DateTime(2030, 1, 2),
    );

    await db.saveTask(user.id, task);
    var stored = (await db.tasksForUser(user.id)).single;
    expect(stored.id, task.id);
    expect(stored.title, 'Write report');
    expect(stored.notes, 'Two pages');
    expect(stored.priority, TaskPriority.high);
    expect(stored.dueDate, DateTime(2030, 1, 2));
    expect(stored.isDone, isFalse);
    expect(stored.createdAt, task.createdAt);

    await db.saveTask(user.id, task.copyWith(isDone: true, clearDueDate: true));
    stored = (await db.tasksForUser(user.id)).single;
    expect(stored.isDone, isTrue);
    expect(stored.dueDate, isNull);

    await db.deleteTask(user.id, task.id);
    expect(await db.tasksForUser(user.id), isEmpty);
  });

  test('tasks are separated by user', () async {
    final jane = await insertTestUser(db);
    final sam = await insertTestUser(db, name: 'Sam', email: 'sam@example.com');
    final janesTask = Task.create(title: "Jane's task");
    await db.saveTask(jane.id, janesTask);
    await db.saveTask(sam.id, Task.create(title: "Sam's task"));

    expect((await db.tasksForUser(jane.id)).single.title, "Jane's task");
    expect((await db.tasksForUser(sam.id)).single.title, "Sam's task");

    // One user cannot delete another user's task.
    await db.deleteTask(sam.id, janesTask.id);
    expect(await db.tasksForUser(jane.id), hasLength(1));
  });

  test('deleteCompletedTasks only removes completed tasks', () async {
    final user = await insertTestUser(db);
    await db.saveTask(user.id, Task.create(title: 'open'));
    await db.saveTask(
      user.id,
      Task.create(title: 'done').copyWith(isDone: true),
    );

    expect(await db.deleteCompletedTasks(user.id), 1);
    expect((await db.tasksForUser(user.id)).single.title, 'open');
  });

  test('a task must belong to an existing user (foreign key)', () async {
    expect(
      () => db.saveTask(999, Task.create(title: 'orphan')),
      throwsA(isA<DatabaseException>()),
    );
  });
}
