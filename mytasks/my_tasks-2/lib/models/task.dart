import 'package:flutter/material.dart';

/// Task priority levels supported by the app.
enum TaskPriority {
  high('High', Color(0xFFEF4444)),
  medium('Medium', Color(0xFFF59E0B)),
  low('Low', Color(0xFF10B981));

  const TaskPriority(this.label, this.color);

  /// Display label shown in the UI.
  final String label;

  /// Accent color associated with this priority.
  final Color color;
}

/// Immutable task model. Completed state changes create a new instance.
@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.priority,
    this.isDone = false,
  });

  final int id;
  final String title;
  final TaskPriority priority;
  final bool isDone;

  Task copyWith({bool? isDone}) {
    return Task(
      id: id,
      title: title,
      priority: priority,
      isDone: isDone ?? this.isDone,
    );
  }
}