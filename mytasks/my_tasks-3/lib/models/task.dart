/// Priority level for a task.
enum TaskPriority { high, medium, low }

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
        return 'Low';
    }
  }
}

/// A single task item. Immutable; use copyWith to change fields.
class Task {
  final String id;
  final String title;
  final TaskPriority priority;
  final bool isDone;

  const Task({
    required this.id,
    required this.title,
    required this.priority,
    this.isDone = false,
  });

  Task copyWith({bool? isDone}) {
    return Task(
      id: id,
      title: title,
      priority: priority,
      isDone: isDone ?? this.isDone,
    );
  }
}
