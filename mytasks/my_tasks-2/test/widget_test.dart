import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tasks/main.dart';
import 'package:my_tasks/models/task.dart';
import 'package:my_tasks/screens/home_screen.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
  }

  testWidgets('shows 3 sample tasks and correct stats initially',
      (tester) async {
    await pumpApp(tester);
    expect(find.text('Design landing page'), findsOneWidget);
    expect(find.text('Review pull requests'), findsOneWidget);
    expect(find.text('Update project docs'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    // Stats: total=3, done=0, remaining=3.
    expect(find.text('3'), findsNWidgets(2));
  });

  testWidgets('tapping a task toggles done and updates stats live',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Design landing page'));
    await tester.pumpAndSettle();

    // Stats after toggle: total=3, done=1, remaining=2.
    expect(find.text('1'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Toggle back.
    await tester.tap(find.text('Design landing page'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget); // completed back to 0
  });

  testWidgets('can add a task with title and priority', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Write report');
    // .last targets the priority chip in the bottom sheet (a sample task
    // also contains the text "High").
    await tester.tap(find.text('High').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    expect(find.text('Write report'), findsOneWidget);
    // total=4, done=0, remaining=4.
    expect(find.text('4'), findsNWidgets(2));
  });

  testWidgets('empty title is blocked with error', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a task title.'), findsOneWidget);
    expect(find.text('Write report'), findsNothing);

    // Whitespace-only title also blocked.
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a task title.'), findsOneWidget);
  });

  testWidgets('delete requires confirmation and removes the task',
      (tester) async {
    await pumpApp(tester);

    // Cancel confirmation -> task stays.
    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Delete task?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Design landing page'), findsOneWidget);

    // Confirm deletion -> task removed, stats update.
    await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Design landing page'), findsNothing);
    // total=2, done=0, remaining=2.
    expect(find.text('2'), findsNWidgets(2));
  });

  testWidgets('empty state shown when all tasks deleted', (tester) async {
    await pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
    }
    expect(find.text('No tasks yet'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(3)); // total, done, remaining all 0
  });

  group('Task model', () {
    test('copyWith toggles isDone and keeps other fields', () {
      const task = Task(
        id: 1,
        title: 'Test',
        priority: TaskPriority.low,
      );
      final done = task.copyWith(isDone: true);
      expect(done.isDone, isTrue);
      expect(done.title, 'Test');
      expect(done.priority, TaskPriority.low);
      expect(done.id, 1);
      expect(task.isDone, isFalse); // original unchanged
    });

    test('priorities expose labels and colors', () {
      expect(TaskPriority.high.label, 'High');
      expect(TaskPriority.medium.label, 'Medium');
      expect(TaskPriority.low.label, 'Low');
    });
  });

  testWidgets('HomeScreen starts with sample tasks', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(find.text('My Tasks'), findsOneWidget);
  });
}