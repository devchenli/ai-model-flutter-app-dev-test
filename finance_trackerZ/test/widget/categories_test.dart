import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/features/categories/categories_page.dart';
import '../helpers/test_helpers.dart';
import '../helpers/widget_harness.dart';

Finder rowFinder(String name) => find.ancestor(
      of: find.text(name),
      matching: find.byType(ListTile),
    );

void main() {
  testWidgets('展示默认收入与支出分类', (tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(wrapWithStore(const CategoriesPage(), store));
    await tester.pump();

    expect(find.text('支出分类'), findsOneWidget);
    expect(find.text('收入分类'), findsOneWidget);
    expect(find.text('餐饮'), findsOneWidget);
    expect(find.text('工资'), findsOneWidget);
    expect(find.text('默认分类'), findsWidgets);
  });

  testWidgets('新增自定义分类', (tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(wrapWithStore(const CategoriesPage(), store));
    await tester.pump();

    await tester.tap(find.text('新增分类'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '宠物');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await settleAfterMutation(tester);

    expect(find.text('宠物'), findsOneWidget);
    expect(find.text('自定义'), findsWidgets);
  });

  testWidgets('编辑（改名）自定义分类', (tester) async {
    final store = await setupStore(tester);
    await seedAsync(tester, (s) => s.addCategory('宠物', TransactionType.expense),
        store: store);
    await tester.pumpWidget(wrapWithStore(const CategoriesPage(), store));
    await tester.pump();

    await tester.tap(find.descendant(
        of: rowFinder('宠物'), matching: find.byIcon(Icons.edit_outlined)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '宠物用品');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await settleAfterMutation(tester);

    expect(find.text('宠物用品'), findsOneWidget);
    expect(find.text('宠物'), findsNothing);
  });

  testWidgets('删除无交易的自定义分类需确认', (tester) async {
    final store = await setupStore(tester);
    await seedAsync(tester, (s) => s.addCategory('宠物', TransactionType.expense),
        store: store);
    await tester.pumpWidget(wrapWithStore(const CategoriesPage(), store));
    await tester.pump();

    await tester.tap(find.descendant(
        of: rowFinder('宠物'), matching: find.byIcon(Icons.delete_outline)));
    await tester.pumpAndSettle();
    expect(find.text('删除分类'), findsOneWidget);
    expect(find.textContaining('确定删除分类「宠物」吗'), findsOneWidget);

    // 取消
    await tester.tap(find.widgetWithText(TextButton, '取消'));
    await tester.pumpAndSettle();
    expect(find.text('宠物'), findsOneWidget);

    // 确认删除
    await tester.tap(find.descendant(
        of: rowFinder('宠物'), matching: find.byIcon(Icons.delete_outline)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await settleAfterMutation(tester);
    expect(find.text('宠物'), findsNothing);
  });

  testWidgets('删除被交易使用的分类：提示迁移且交易不丢失', (tester) async {
    final store = await setupStore(tester);
    await seedAsync(tester, (s) async {
      await s.addCategory('宠物', TransactionType.expense);
      final petId = categoryIdByName(s, '宠物');
      await s.addTransaction(
        amountCents: 5000,
        type: TransactionType.expense,
        categoryId: petId,
        date: DateTime.now(),
        note: '猫粮',
      );
    }, store: store);
    await tester.pumpWidget(wrapWithStore(const CategoriesPage(), store));
    await tester.pump();

    await tester.tap(find.descendant(
        of: rowFinder('宠物'), matching: find.byIcon(Icons.delete_outline)));
    await tester.pumpAndSettle();

    // 确认弹窗中说明交易将被迁移
    expect(find.textContaining('分类「宠物」下有 1 笔交易'),
        findsOneWidget);
    expect(find.textContaining('自动归入'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await settleAfterMutation(tester);

    expect(find.text('宠物'), findsNothing);
    // 交易仍然存在（已迁移到「其他」），无悬空引用
    expect(store.transactions.length, 1);
    expect(store.transactions.single.categoryId, categoryIdByName(store, '其他'));
  });
}
