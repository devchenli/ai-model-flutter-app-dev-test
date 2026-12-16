import 'package:flutter/material.dart';

import '../models/task.dart';
import '../widgets/add_task_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/stat_header.dart';
import '../widgets/task_tile.dart';

/// Single-page home screen hosting the whole task management flow.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _nextId = 4;

  // In-memory task list; starts with 3 sample tasks.
  List<Task> _tasks = const [
    Task(id: 1, title: 'Design landing page', priority: TaskPriority.high),
    Task(id: 2, title: 'Review pull requests', priority: TaskPriority.medium),
    Task(id: 3, title: 'Update project docs', priority: TaskPriority.low),
  ];

  int get _doneCount => _tasks.where((t) => t.isDone).length;

  void _toggleTask(int id) {
    setState(() {
      _tasks = [
        for (final task in _tasks)
          if (task.id == id) task.copyWith(isDone: !task.isDone) else task,
      ];
    });
  }

  Future<void> _confirmDelete(Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() {
        _tasks = _tasks.where((t) => t.id != task.id).toList();
      });
    }
  }

  void _showAddSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddTaskSheet(
        onAdd: (title, priority) {
          final task = Task(id: _nextId++, title: title, priority: priority);
          setState(() => _tasks = [..._tasks, task]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Tasks',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFFF6F7FB),
        foregroundColor: const Color(0xFF1F2340),
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        backgroundColor: const Color(0xFF5B5FE9),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Task'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: StatHeader(total: _tasks.length, done: _doneCount),
            ),
            Expanded(
              child: _tasks.isEmpty
                  ? const EmptyState()
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      itemCount: _tasks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        return TaskTile(
                          task: task,
                          onTap: () => _toggleTask(task.id),
                          onDelete: () => _confirmDelete(task),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}