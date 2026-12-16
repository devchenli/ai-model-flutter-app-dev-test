import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tasks/main.dart';
import 'package:my_tasks/models/task.dart';
import 'package:my_tasks/state/task_store.dart';

void main() {
  group('TaskStore', () {
    test('starts with 3 sample tasks, 1 done', () {
      final store = TaskStore();
      expect(store.totalCount, 3);
      expect(store.doneCount, 1);
    });

    test('addTask trims title and rejects empty titles', () {
      final store = TaskStore();
      store.addTask('   ', TaskPriority.low);
      expect(store.totalCount, 3);
      store.addTask('  Real task  ', TaskPriority.high);
      expect(store.totalCount, 4);
      expect(store.tasks.last.title, 'Real task');
    });

    test('toggleTask flips done state and updates counts', () {
      final store = TaskStore();
      final id = store.tasks.first.id;
      expect(store.tasks.first.isDone, isFalse);
      store.toggleTask(id);
      expect(store.tasks.first.isDone, isTrue);
      expect(store.doneCount, 2);
      store.toggleTask(id);
      expect(store.doneCount, 1);
    });

    test('removeTask decreases count', () {
      final store = TaskStore();
      store.removeTask(store.tasks.first.id);
      expect(store.totalCount, 2);
    });
  });

  group('My Tasks widget', () {
    Future<void> pumpApp(WidgetTester tester, {TaskStore? store}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MyTasksApp(storeOverride: store));
      await tester.pumpAndSettle();
    }

    testWidgets('shows 3 tasks and correct stats initially', (tester) async {
      await pumpApp(tester);
      expect(find.text('My Tasks'), findsOneWidget);
      expect(find.text('Review quarterly report'), findsOneWidget);
      expect(find.text('HIGH'), findsOneWidget);
      expect(find.text('3'), findsOneWidget); // total
      expect(find.text('1'), findsOneWidget); // done
    });

    testWidgets('tapping a task toggles completion and stats update',
        (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Clean up inbox'));
      await tester.pumpAndSettle();
      // Was done (1), now undone (0).
      expect(find.text('0'), findsOneWidget);
      await tester.tap(find.text('Clean up inbox'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('empty title is blocked by validation', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('New Task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Task'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a task title'), findsOneWidget);
      // Sheet still open, no new task added.
      expect(find.text('No tasks yet'), findsNothing);
    });

    testWidgets('adding a task with title works and updates total',
        (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('New Task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Buy milk');
      await tester.tap(find.text('High'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Task'));
      await tester.pumpAndSettle();
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('4'), findsOneWidget); // new total
      expect(find.text('HIGH'), findsWidgets);
    });

    testWidgets('delete requires confirmation', (tester) async {
      await pumpApp(tester);
      await tester.longPress(find.text('Clean up inbox'));
      await tester.pumpAndSettle();
      expect(find.text('Delete task?'), findsOneWidget);
      // Cancel keeps the task.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Clean up inbox'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('confirming delete removes task and updates stats',
        (tester) async {
      await pumpApp(tester);
      await tester.longPress(find.text('Clean up inbox'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Clean up inbox'), findsNothing);
      expect(find.text('2'), findsOneWidget); // new total
      expect(find.text('0'), findsOneWidget); // done count
    });

    testWidgets('shows empty state when no tasks exist', (tester) async {
      final store = TaskStore();
      store.removeTask(store.tasks.first.id);
      store.removeTask(store.tasks[1].id);
      store.removeTask(store.tasks.last.id);
      await pumpApp(tester, store: store);
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.text('0'), findsWidgets);
    });
  });
}
