import '../models/task.dart';

/// Simple in-memory store for tasks. No persistence, no external deps.
class TasksController {
  final List<Task> _tasks = [];

  TasksController() {
    // 3 sample tasks (requirement: initial 3 tasks).
    _tasks.addAll([
      Task(
        id: '1',
        title: 'Review project requirements',
        priority: TaskPriority.high,
        isDone: true,
      ),
      Task(
        id: '2',
        title: 'Design the home page UI',
        priority: TaskPriority.medium,
      ),
      Task(
        id: '3',
        title: 'Fix login bug',
        priority: TaskPriority.low,
      ),
    ]);
  }

  List<Task> get tasks => List.unmodifiable(_tasks);

  int get totalCount => _tasks.length;

  int get completedCount => _tasks.where((t) => t.isDone).length;

  void add(String title, TaskPriority priority) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return; // Empty titles are rejected here too.
    _tasks.add(
      Task(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: trimmed,
        priority: priority,
      ),
    );
  }

  void toggleDone(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index >= 0) {
      _tasks[index] = _tasks[index].copyWith(isDone: !_tasks[index].isDone);
    }
  }

  void remove(String id) {
    _tasks.removeWhere((t) => t.id == id);
  }
}
