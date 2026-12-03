import 'dart:math';

enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);

  final String label;
}

/// A single to-do item (one row of the `tasks` table).
///
/// Instances are immutable; use [copyWith] to change one.
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    this.notes = '',
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.isDone = false,
  });

  /// Creates a brand-new task with a unique id.
  factory Task.create({
    required String title,
    String notes = '',
    TaskPriority priority = TaskPriority.medium,
    DateTime? dueDate,
  }) {
    final now = DateTime.now();
    return Task(
      id: '${now.microsecondsSinceEpoch}-${_random.nextInt(1000000)}',
      title: title,
      notes: notes,
      priority: priority,
      dueDate: dueDate,
      createdAt: now,
    );
  }

  static final _random = Random();

  final String id;
  final String title;
  final String notes;
  final TaskPriority priority;
  final DateTime? dueDate;
  final bool isDone;
  final DateTime createdAt;

  /// True when the task is still open and its due date is before today.
  bool get isOverdue {
    final due = dueDate;
    if (isDone || due == null) return false;
    final now = DateTime.now();
    return due.isBefore(DateTime(now.year, now.month, now.day));
  }

  Task copyWith({
    String? title,
    String? notes,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? isDone,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      priority: priority ?? this.priority,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      isDone: isDone ?? this.isDone,
      createdAt: createdAt,
    );
  }
}
