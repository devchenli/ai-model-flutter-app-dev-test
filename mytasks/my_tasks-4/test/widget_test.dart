import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tasks/main.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MyTasksApp());
    await tester.pumpAndSettle();
  }

  testWidgets('shows 3 initial tasks and correct stats', (tester) async {
    await pumpApp(tester);
    expect(find.text('Buy groceries'), findsOneWidget);
    expect(find.text('Send weekly report'), findsOneWidget);
    expect(find.text('Read 20 pages'), findsOneWidget);
    // Total badge = 3, Done badge = 1
    expect(find.text('3'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('adding a task updates stats', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Write tests');
    await tester.tap(find.widgetWithText(ChoiceChip, 'High')); // pick High priority
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    expect(find.text('Write tests'), findsOneWidget);
    expect(find.text('High'), findsWidgets); // chip label
    expect(find.text('4'), findsOneWidget); // total updated
  });

  testWidgets('empty title is blocked', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter a title.'), findsOneWidget);
    expect(find.text('Write tests'), findsNothing);
    expect(find.text('3'), findsOneWidget); // total unchanged
  });

  testWidgets('whitespace-only title is blocked', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '   ');
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a title.'), findsOneWidget);
  });

  testWidgets('tapping a task toggles done state and stats', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Buy groceries'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget); // done count 1 -> 2
    // Toggle back
    await tester.tap(find.text('Buy groceries'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('delete requires confirmation and removes task', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Delete task?'), findsOneWidget);

    // Cancel keeps the task
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsOneWidget);

    // Confirm removes it
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsNothing);
    expect(find.text('2'), findsWidgets); // total 3 -> 2
  });

  testWidgets('empty state shows when no tasks remain', (tester) async {
    await pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
    }
    expect(find.text('No tasks yet'), findsOneWidget);
    expect(find.text('0'), findsWidgets); // Total and Done badges = 0
  });
}
