import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/services/task_store.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('adds, updates, toggles and deletes tasks', () {
    final store = TaskStore(prefs, 'jane@example.com');
    final task = Task.create(title: 'Buy milk');

    store.save(task);
    expect(store.totalCount, 1);

    store.save(task.copyWith(title: 'Buy oat milk'));
    expect(store.totalCount, 1);
    expect(store.findById(task.id)!.title, 'Buy oat milk');

    store.toggleDone(task.id);
    expect(store.completedCount, 1);
    expect(store.completionRate, 1);

    store.delete(task.id);
    expect(store.totalCount, 0);
  });

  test('filters tasks and clears completed ones', () {
    final store = TaskStore(prefs, 'jane@example.com')
      ..save(Task.create(title: 'A'))
      ..save(Task.create(title: 'B'))
      ..save(Task.create(title: 'C'));
    store.toggleDone(store.tasksFor(TaskFilter.all).first.id);

    expect(store.countFor(TaskFilter.all), 3);
    expect(store.countFor(TaskFilter.active), 2);
    expect(store.countFor(TaskFilter.done), 1);

    expect(store.clearCompleted(), 1);
    expect(store.totalCount, 2);
    expect(store.completedCount, 0);
  });

  test('sorts open tasks first, then by due date, then by priority', () {
    final today = DateTime.now();
    final store = TaskStore(prefs, 'jane@example.com')
      ..save(Task.create(title: 'no date, low', priority: TaskPriority.low))
      ..save(Task.create(title: 'no date, high', priority: TaskPriority.high))
      ..save(
        Task.create(
          title: 'later',
          dueDate: today.add(const Duration(days: 5)),
        ),
      )
      ..save(
        Task.create(title: 'soon', dueDate: today.add(const Duration(days: 1))),
      )
      ..save(Task.create(title: 'done').copyWith(isDone: true));

    expect(store.tasksFor(TaskFilter.all).map((t) => t.title), [
      'soon',
      'later',
      'no date, high',
      'no date, low',
      'done',
    ]);
  });

  test('counts overdue tasks, ignoring completed ones', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final store = TaskStore(prefs, 'jane@example.com')
      ..save(Task.create(title: 'late', dueDate: yesterday))
      ..save(
        Task.create(
          title: 'late but done',
          dueDate: yesterday,
        ).copyWith(isDone: true),
      )
      ..save(Task.create(title: 'today', dueDate: DateTime.now()));

    expect(store.overdueCount, 1);
  });

  test('tasks are saved per user and survive a restart', () {
    TaskStore(prefs, 'jane@example.com').save(
      Task.create(
        title: 'Persisted',
        notes: 'with notes',
        priority: TaskPriority.high,
        dueDate: DateTime(2030, 1, 2),
      ),
    );

    final reloaded = TaskStore(prefs, 'jane@example.com');
    final task = reloaded.tasksFor(TaskFilter.all).single;
    expect(task.title, 'Persisted');
    expect(task.notes, 'with notes');
    expect(task.priority, TaskPriority.high);
    expect(task.dueDate, DateTime(2030, 1, 2));

    expect(TaskStore(prefs, 'someone@else.com').totalCount, 0);
  });

  test('copyWith can clear the due date', () {
    final task = Task.create(title: 'x', dueDate: DateTime(2030));
    expect(task.copyWith(clearDueDate: true).dueDate, isNull);
    expect(task.copyWith(title: 'y').dueDate, DateTime(2030));
  });
}
