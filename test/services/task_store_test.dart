import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/data/app_database.dart';
import 'package:taskflow/models/app_user.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/services/task_store.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AppUser user;

  setUp(() async {
    db = await openTestDatabase();
    user = await insertTestUser(db);
  });
  tearDown(() => db.close());

  Future<TaskStore> loadedStore([AppUser? owner]) async {
    final store = TaskStore(db, (owner ?? user).id);
    await store.load();
    return store;
  }

  test('starts loading and finishes with the stored tasks', () async {
    await db.saveTask(user.id, Task.create(title: 'Already saved'));
    final store = TaskStore(db, user.id);
    expect(store.isLoading, isTrue);

    await store.load();

    expect(store.isLoading, isFalse);
    expect(store.tasksFor(TaskFilter.all).single.title, 'Already saved');
  });

  test('adds, updates, toggles and deletes tasks', () async {
    final store = await loadedStore();
    final task = Task.create(title: 'Buy milk');

    await store.save(task);
    expect(store.totalCount, 1);

    await store.save(task.copyWith(title: 'Buy oat milk'));
    expect(store.totalCount, 1);
    expect(store.findById(task.id)!.title, 'Buy oat milk');

    await store.toggleDone(task.id);
    expect(store.completedCount, 1);
    expect(store.completionRate, 1);

    await store.delete(task.id);
    expect(store.totalCount, 0);
  });

  test('every change is written to the database', () async {
    final store = await loadedStore();
    final keep = Task.create(title: 'Keep', priority: TaskPriority.high);
    final remove = Task.create(title: 'Remove');
    await store.save(keep);
    await store.save(remove);
    await store.toggleDone(keep.id);
    await store.delete(remove.id);

    final reloaded = await loadedStore();
    final task = reloaded.tasksFor(TaskFilter.all).single;
    expect(task.title, 'Keep');
    expect(task.priority, TaskPriority.high);
    expect(task.isDone, isTrue);
  });

  test('filters tasks and clears completed ones', () async {
    final store = await loadedStore();
    await store.save(Task.create(title: 'A'));
    await store.save(Task.create(title: 'B'));
    await store.save(Task.create(title: 'C'));
    await store.toggleDone(store.tasksFor(TaskFilter.all).first.id);

    expect(store.countFor(TaskFilter.all), 3);
    expect(store.countFor(TaskFilter.active), 2);
    expect(store.countFor(TaskFilter.done), 1);

    expect(await store.clearCompleted(), 1);
    expect(store.totalCount, 2);
    expect((await loadedStore()).totalCount, 2);
  });

  test('sorts open tasks first, then by due date, then by priority', () async {
    final today = DateTime.now();
    final store = await loadedStore();
    await store.save(
      Task.create(title: 'no date, low', priority: TaskPriority.low),
    );
    await store.save(
      Task.create(title: 'no date, high', priority: TaskPriority.high),
    );
    await store.save(
      Task.create(title: 'later', dueDate: today.add(const Duration(days: 5))),
    );
    await store.save(
      Task.create(title: 'soon', dueDate: today.add(const Duration(days: 1))),
    );
    await store.save(Task.create(title: 'done').copyWith(isDone: true));

    expect(store.tasksFor(TaskFilter.all).map((t) => t.title), [
      'soon',
      'later',
      'no date, high',
      'no date, low',
      'done',
    ]);
  });

  test('counts overdue tasks, ignoring completed ones', () async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final store = await loadedStore();
    await store.save(Task.create(title: 'late', dueDate: yesterday));
    await store.save(
      Task.create(
        title: 'late but done',
        dueDate: yesterday,
      ).copyWith(isDone: true),
    );
    await store.save(Task.create(title: 'today', dueDate: DateTime.now()));

    expect(store.overdueCount, 1);
  });

  test('each user only sees their own tasks', () async {
    final other = await insertTestUser(
      db,
      name: 'Sam',
      email: 'sam@example.com',
    );
    await (await loadedStore()).save(Task.create(title: "Jane's task"));

    expect((await loadedStore(other)).totalCount, 0);
  });

  test('copyWith can clear the due date', () {
    final task = Task.create(title: 'x', dueDate: DateTime(2030));
    expect(task.copyWith(clearDueDate: true).dueDate, isNull);
    expect(task.copyWith(title: 'y').dueDate, DateTime(2030));
  });
}
