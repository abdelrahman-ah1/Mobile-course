import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Holds one user's tasks and saves every change to the device.
class TaskStore extends ChangeNotifier {
  TaskStore(this._prefs, String ownerEmail)
    : _storageKey = 'tasks.$ownerEmail' {
    _load();
  }

  final SharedPreferences _prefs;
  final String _storageKey;
  final List<Task> _tasks = [];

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

  /// Adds [task], or replaces the stored task with the same id.
  void save(Task task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) {
      _tasks.add(task);
    } else {
      _tasks[index] = task;
    }
    _commit();
  }

  void toggleDone(String id) {
    final task = findById(id);
    if (task == null) return;
    save(task.copyWith(isDone: !task.isDone));
  }

  void delete(String id) {
    _tasks.removeWhere((t) => t.id == id);
    _commit();
  }

  /// Removes every completed task and returns how many were removed.
  int clearCompleted() {
    final before = _tasks.length;
    _tasks.removeWhere((t) => t.isDone);
    final removed = before - _tasks.length;
    if (removed > 0) _commit();
    return removed;
  }

  void _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _tasks.addAll(
        decoded.map((json) => Task.fromJson(json as Map<String, dynamic>)),
      );
    } on Object catch (error) {
      // Unreadable data should not crash the app; start with an empty list.
      debugPrint('Could not load tasks: $error');
    }
  }

  void _commit() {
    notifyListeners();
    final encoded = jsonEncode(_tasks.map((t) => t.toJson()).toList());
    unawaited(_prefs.setString(_storageKey, encoded));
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
