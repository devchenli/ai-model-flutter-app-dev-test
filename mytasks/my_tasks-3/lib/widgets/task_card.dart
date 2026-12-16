import 'package:flutter/material.dart';

import '../models/task.dart';

/// One row in the task list.
class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final Future<bool> Function() confirmDelete;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.confirmDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFE5484D),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      // Confirmation happens before dismissal is applied.
      confirmDismiss: (_) => confirmDelete(),
      onDismissed: (_) => onDelete(),
      child: _buildCard(),
    );
  }

  Future<void> _onDeletePressed() async {
    if (await confirmDelete()) onDelete();
  }

  Widget _buildCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  task.isDone
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: task.isDone
                      ? const Color(0xFF30A46C)
                      : const Color(0xFFB0B5C0),
                  size: 26,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: task.isDone
                              ? const Color(0xFF9AA0AC)
                              : const Color(0xFF1C2033),
                          decoration:
                              task.isDone ? TextDecoration.lineThrough : null,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      _PriorityBadge(priority: task.priority),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _onDeletePressed,
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFB0B5C0),
                    size: 22,
                  ),
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final TaskPriority priority;

  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = switch (priority) {
      TaskPriority.high => (const Color(0xFFE5484D), const Color(0xFFFDE7E9)),
      TaskPriority.medium => (const Color(0xFFD97706), const Color(0xFFFEF3C7)),
      TaskPriority.low => (const Color(0xFF30A46C), const Color(0xFFE6F6EC)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        priority.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
