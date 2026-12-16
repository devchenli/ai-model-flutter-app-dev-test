import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'harness.dart';

void main() {
  testWidgets('categories screen lists income and expense groups',
      (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);
    await tapNav(tester, '分类');

    expect(find.text('支出分类'), findsOneWidget);
    expect(find.text('收入分类'), findsOneWidget);
    expect(find.text('餐饮'), findsWidgets);
    expect(find.text('工资'), findsWidgets);
    // All seeded categories are defaults.
    expect(find.text('默认分类'), findsNWidgets(12));
  });

  testWidgets('adds a custom category through the UI', (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);
    await tapNav(tester, '分类');

    // First 新增 button belongs to the expense group.
    await tester.tap(find.text('新增').first);
    await tester.pumpAndSettle();
    expect(find.text('新增支出分类'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '宠物');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('宠物'), findsOneWidget);
    expect(
      store.categoriesOf(TransactionType.expense).length,
      8,
    );
  });

  testWidgets('default category delete button is disabled', (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);
    await tapNav(tester, '分类');

    // Find the delete button on the 餐饮 tile.
    final foodTile = find.ancestor(
      of: find.text('餐饮'),
      matching: find.byType(ListTile),
    );
    final deleteButtons = find.descendant(
      of: foodTile,
      matching: find.byIcon(Icons.delete_outline),
    );
    expect(deleteButtons, findsOneWidget);
    final button = tester.widget<IconButton>(
      find.ancestor(
        of: deleteButtons,
        matching: find.byType(IconButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('deleting an in-use custom category is blocked with a message',
      (tester) async {
    final store = await buildTestStore();
    // Pre-create a custom category and a transaction using it.
    final custom = await store.addCategory(
      name: '健身',
      type: TransactionType.expense,
    );
    await store.addTransaction(
      amountCents: 10000,
      type: TransactionType.expense,
      categoryId: custom.id,
      date: DateTime.now(),
    );
    await pumpApp(tester, store);
    await tapNav(tester, '分类');

    final fitnessTile = find.ancestor(
      of: find.text('健身'),
      matching: find.byType(ListTile),
    );
    await tester.tap(
      find.descendant(
        of: fitnessTile,
        matching: find.byIcon(Icons.delete_outline),
      ),
    );
    await tester.pumpAndSettle();
    // Confirm the delete dialog.
    expect(find.textContaining('删除分类'), findsOneWidget);
    await tester.tap(find.text('删除').last);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('无法删除'),
      findsOneWidget,
    );
    // Category and transaction remain intact.
    expect(find.text('健身'), findsOneWidget);
    expect(store.categoryById(custom.id), isNotNull);
    expect(store.filteredTransactions.single.categoryId, custom.id);
  });
}
