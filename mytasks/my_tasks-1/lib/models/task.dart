/// Task priority levels.
enum TaskPriority { high, medium, low }

/// A single task item. Immutable; toggling creates a copy.
class Task {
  Task({
    required this.id,
    required this.title,
    required this.priority,
    this.isDone = false,
  });

  final String id;
  final String title;
  final TaskPriority priority;
  final bool isDone;

  Task copyWith({bool? isDone}) => Task(
        id: id,
        title: title,
        priority: priority,
        isDone: isDone ?? this.isDone,
      );
}
