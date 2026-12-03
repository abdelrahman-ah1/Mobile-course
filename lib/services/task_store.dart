import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/task.dart';

enum TaskFilter {
  all('All'),
  active('Active'),
  done('Done');

  const TaskFilter(this.label);

  final String label;

  bool matches(Task task) => switch (this) {
    TaskFilter.all => true,
    TaskFilter.active => !task.isDone,
    TaskFilter.done => task.isDone,
  };
}

/// Holds one user's tasks for the UI and saves every change to the database.
///
/// Changes are applied to the in-memory list first, so the screen updates
/// immediately, and then written to the database. Each method returns a
/// future that completes once the database write is done.
class TaskStore extends ChangeNotifier {
  TaskStore(this._db, this._userId);

  final AppDatabase _db;
  final int _userId;
  final List<Task> _tasks = [];
  bool _isLoading = true;
  bool _isDisposed = false;

  /// True until [load] has read the tasks from the database.
  bool get isLoading => _isLoading;

  int get totalCount => _tasks.length;
  int get completedCount => _tasks.where((t) => t.isDone).length;
  int get activeCount => totalCount - completedCount;
  int get overdueCount => _tasks.where((t) => t.isOverdue).length;
  double get completionRate =>
      totalCount == 0 ? 0 : completedCount / totalCount;

  int countFor(TaskFilter filter) => _tasks.where(filter.matches).length;

  /// Tasks matching [filter]: open tasks first, then by due date (soonest
  /// first, undated last), then by priority, then newest first.
  List<Task> tasksFor(TaskFilter filter) {
    return _tasks.where(filter.matches).toList()..sort(_compare);
  }

  Task? findById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// Reads the user's tasks from the database.
  Future<void> load() async {
    final tasks = await _db.tasksForUser(_userId);
    _tasks
      ..clear()
      ..addAll(tasks);
    _isLoading = false;
    _notify();
  }

  /// Adds [task], or replaces the stored task with the same id.
  Future<void> save(Task task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) {
      _tasks.add(task);
    } else {
      _tasks[index] = task;
    }
    _notify();
    return _db.saveTask(_userId, task);
  }

  Future<void> toggleDone(String id) async {
    final task = findById(id);
    if (task == null) return;
    await save(task.copyWith(isDone: !task.isDone));
  }

  Future<void> delete(String id) {
    _tasks.removeWhere((t) => t.id == id);
    _notify();
    return _db.deleteTask(_userId, id);
  }

  /// Removes every completed task and returns how many were removed.
  Future<int> clearCompleted() async {
    final before = _tasks.length;
    _tasks.removeWhere((t) => t.isDone);
    final removed = before - _tasks.length;
    if (removed == 0) return 0;
    _notify();
    await _db.deleteCompletedTasks(_userId);
    return removed;
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  void _notify() {
    // A database call can finish after the user has signed out and this
    // store was disposed; there is nobody left to notify then.
    if (!_isDisposed) notifyListeners();
  }

  static int _compare(Task a, Task b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;

    final aDue = a.dueDate;
    final bDue = b.dueDate;
    if (aDue != bDue) {
      if (aDue == null) return 1;
      if (bDue == null) return -1;
      final byDate = aDue.compareTo(bDue);
      if (byDate != 0) return byDate;
    }

    final byPriority = b.priority.index.compareTo(a.priority.index);
    if (byPriority != 0) return byPriority;
    return b.createdAt.compareTo(a.createdAt);
  }
}
