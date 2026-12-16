import 'package:flutter/material.dart';

import '../controllers/tasks_controller.dart';
import '../models/task.dart';
import '../widgets/add_task_sheet.dart';
import '../widgets/task_card.dart';

/// The single page of the app: header, stats, task list and add button.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TasksController _controller = TasksController();

  Future<bool> _confirmDelete(Task task) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be deleted permanently.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE5484D)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _addTask() async {
    final task = await AddTaskSheet.show(context);
    if (task != null) {
      setState(() => _controller.add(task.title, task.priority));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _controller.tasks;
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5FA),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'My Tasks',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1C2033),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _StatsBar(
                    total: _controller.totalCount,
                    completed: _controller.completedCount,
                  ),
                ],
              ),
            ),
            Expanded(
              child: tasks.isEmpty
                  ? const EmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        return TaskCard(
                          task: task,
                          onTap: () => setState(
                            () => _controller.toggleDone(task.id),
                          ),
                          confirmDelete: () => _confirmDelete(task),
                          onDelete: () => setState(
                            () => _controller.remove(task.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        backgroundColor: const Color(0xFF5B5FE9),
        icon: const Icon(Icons.add),
        label: const Text(
          'New Task',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  final int total;
  final int completed;

  const _StatsBar({required this.total, required this.completed});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatChip(
          icon: Icons.assignment_outlined,
          label: '$total Total',
          color: const Color(0xFF5B5FE9),
          bg: const Color(0xFFE9EAFC),
        ),
        const SizedBox(width: 10),
        _StatChip(
          icon: Icons.check_circle_outline,
          label: '$completed Done',
          color: const Color(0xFF30A46C),
          bg: const Color(0xFFE6F6EC),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.task_alt,
            size: 72,
            color: const Color(0xFFC6CAD6),
          ),
          const SizedBox(height: 16),
          const Text(
            'No tasks yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap "New Task" to add your first one.',
            style: TextStyle(fontSize: 14, color: Color(0xFF9AA0AC)),
          ),
        ],
      ),
    );
  }
}
