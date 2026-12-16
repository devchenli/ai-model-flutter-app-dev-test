import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_tasks/main.dart';

Widget app() => const MyApp();

Future<void> pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(app());
}

void main() {
  testWidgets('shows title, stats and 3 initial tasks', (tester) async {
    await pumpApp(tester);
    expect(find.text('My Tasks'), findsOneWidget);
    expect(find.text('3 Total'), findsOneWidget);
    expect(find.text('1 Done'), findsOneWidget);
    expect(find.text('Review project requirements'), findsOneWidget);
    expect(find.text('Design the home page UI'), findsOneWidget);
    expect(find.text('Fix login bug'), findsOneWidget);
  });

  testWidgets('tap task toggles completion and stats update', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Design the home page UI'));
    await tester.pumpAndSettle();
    expect(find.text('2 Done'), findsOneWidget);
    // Toggle back
    await tester.tap(find.text('Design the home page UI'));
    await tester.pumpAndSettle();
    expect(find.text('1 Done'), findsOneWidget);
  });

  testWidgets('add sheet: empty title is blocked', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();
    expect(find.text('New Task'), findsWidgets);
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    expect(find.text('Title is required.'), findsOneWidget);
    expect(find.text('3 Total'), findsOneWidget);
  });

  testWidgets('add sheet: adds task with selected priority', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Buy milk');
    await tester.tap(find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('High'),
    ));
    await tester.pump();
    await tester.tap(find.text('Add Task'));
    await tester.pumpAndSettle();
    expect(find.text('Buy milk'), findsOneWidget);
    expect(find.text('4 Total'), findsOneWidget);
    // Priority badge shows High (segment label + badge).
    expect(find.text('High'), findsWidgets);
  });

  testWidgets('delete via icon requires confirmation', (tester) async {
    await pumpApp(tester);
    // First delete icon belongs to "Review project requirements".
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Delete task?'), findsOneWidget);
    // Cancel keeps the task
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Review project requirements'), findsOneWidget);
    expect(find.text('3 Total'), findsOneWidget);
    // Confirm deletes it
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Review project requirements'), findsNothing);
    expect(find.text('2 Total'), findsOneWidget);
  });

  testWidgets('empty state appears when all tasks deleted', (tester) async {
    await pumpApp(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
    }
    expect(find.text('No tasks yet'), findsOneWidget);
    expect(find.text('0 Total'), findsOneWidget);
    expect(find.text('0 Done'), findsOneWidget);
  });
}
