/// Data model for a single task. All data is kept in memory.
library;

import 'package:material_ui/material_ui.dart';

enum TaskPriority { high, medium, low }

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
        TaskPriority.high => 'High',
        TaskPriority.medium => 'Medium',
        TaskPriority.low => 'Low',
      };

  Color get color => switch (this) {
        TaskPriority.high => const Color(0xFFE5484D),
        TaskPriority.medium => const Color(0xFFF5A524),
        TaskPriority.low => const Color(0xFF30A46C),
      };
}

class Task {
  Task({
    required this.id,
    required this.title,
    this.priority = TaskPriority.medium,
    this.done = false,
  });

  final String id;
  final String title;
  TaskPriority priority;
  bool done;
}
