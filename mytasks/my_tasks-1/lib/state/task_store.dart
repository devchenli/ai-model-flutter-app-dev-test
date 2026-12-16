import 'package:flutter/foundation.dart';

import '../models/task.dart';

/// In-memory task store. Simple [ChangeNotifier] state, no external deps.
class TaskStore extends ChangeNotifier {
  TaskStore()
      : _tasks = [
          Task(
              id: '1',
              title: 'Review quarterly report',
              priority: TaskPriority.high),
          Task(
              id: '2',
              title: 'Prepare slides for Monday meeting',
              priority: TaskPriority.medium),
          Task(
              id: '3',
              title: 'Clean up inbox',
              priority: TaskPriority.low,
              isDone: true),
        ];

  final List<Task> _tasks;

  List<Task> get tasks => List.unmodifiable(_tasks);
  int get totalCount => _tasks.length;
  int get doneCount => _tasks.where((t) => t.isDone).length;

  void addTask(String title, TaskPriority priority) {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    _tasks.add(Task(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: trimmed,
      priority: priority,
    ));
    notifyListeners();
  }

  void toggleTask(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    _tasks[index] = _tasks[index].copyWith(isDone: !_tasks[index].isDone);
    notifyListeners();
  }

  void removeTask(String id) {
    _tasks.removeWhere((t) => t.id == id);
    notifyListeners();
  }
}
