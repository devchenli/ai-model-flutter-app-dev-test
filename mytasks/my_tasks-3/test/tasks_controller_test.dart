import 'package:flutter_test/flutter_test.dart';
import 'package:my_tasks/controllers/tasks_controller.dart';
import 'package:my_tasks/models/task.dart';

void main() {
  group('TasksController', () {
    test('starts with 3 sample tasks', () {
      final c = TasksController();
      expect(c.totalCount, 3);
      expect(c.completedCount, 1);
    });

    test('add appends task and updates counts', () {
      final c = TasksController();
      c.add('New one', TaskPriority.low);
      expect(c.totalCount, 4);
      expect(c.tasks.last.priority, TaskPriority.low);
    });

    test('add trims title and rejects empty/whitespace titles', () {
      final c = TasksController();
      c.add('   ', TaskPriority.high);
      expect(c.totalCount, 3);
      c.add('  Hello  ', TaskPriority.high);
      expect(c.tasks.last.title, 'Hello');
      expect(c.totalCount, 4);
    });

    test('toggleDone flips completion and updates stats', () {
      final c = TasksController();
      final id = c.tasks[1].id; // "Design the home page UI" (not done)
      c.toggleDone(id);
      expect(c.completedCount, 2);
      expect(c.tasks[1].isDone, isTrue);
      c.toggleDone(id);
      expect(c.completedCount, 1);
      expect(c.tasks[1].isDone, isFalse);
    });

    test('remove deletes only the target task', () {
      final c = TasksController();
      final targetId = c.tasks[0].id;
      c.remove(targetId);
      expect(c.totalCount, 2);
      expect(c.tasks.any((t) => t.id == targetId), isFalse);
      expect(c.tasks[0].id, isNot(targetId));
    });

    test('toggle/remove on unknown id is a no-op', () {
      final c = TasksController();
      c.toggleDone('nope');
      c.remove('nope');
      expect(c.totalCount, 3);
    });
  });
}
