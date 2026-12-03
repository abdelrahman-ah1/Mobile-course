import 'dart:math';

enum TaskPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const TaskPriority(this.label);

  final String label;
}

/// A single to-do item. Instances are immutable; use [copyWith] to change one.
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

  factory Task.fromJson(Map<String, dynamic> json) {
    final dueDate = json['dueDate'] as String?;
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      notes: json['notes'] as String? ?? '',
      priority:
          TaskPriority.values.asNameMap()[json['priority']] ??
          TaskPriority.medium,
      dueDate: dueDate == null ? null : DateTime.parse(dueDate),
      isDone: json['isDone'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'priority': priority.name,
    'dueDate': dueDate?.toIso8601String(),
    'isDone': isDone,
    'createdAt': createdAt.toIso8601String(),
  };
}
