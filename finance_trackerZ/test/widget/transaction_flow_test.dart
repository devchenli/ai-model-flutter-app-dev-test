import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/features/transactions/transactions_page.dart';
import '../helpers/test_helpers.dart';
import '../helpers/widget_harness.dart';

void main() {
  Future<void> pumpEmpty(WidgetTester tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(wrapWithStore(const TransactionsPage(), store));
    await tester.pump();
  }

  testWidgets('空状态：无交易时显示引导文案', (tester) async {
    await pumpEmpty(tester);
    expect(find.text('还没有交易记录\n点击右下角按钮开始记账'), findsOneWidget);
    expect(find.text('共 0 笔'), findsOneWidget);
  });

  testWidgets('新增交易：填写表单保存后出现在列表', (tester) async {
    await pumpEmpty(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('新增交易'), findsOneWidget);

    // 输入金额
    await tester.enterText(find.byType(TextFormField).first, '12.34');
    // 选择分类
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('餐饮').last);
    await tester.pumpAndSettle();
    // 输入备注
    await tester.enterText(find.byType(TextFormField).last, '午餐测试');
    // 保存（内部触发真实异步写库）
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await settleAfterMutation(tester);

    expect(find.text('新增交易'), findsNothing);
    expect(find.text('-12.34'), findsOneWidget);
    expect(find.text('共 1 笔'), findsOneWidget);
  });

  testWidgets('金额校验：0 或非法金额无法保存', (tester) async {
    await pumpEmpty(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('餐饮').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pumpAndSettle();

    // 仍停留在表单页，并显示校验错误
    expect(find.text('新增交易'), findsOneWidget);
    expect(find.text('金额必须大于 0，且最多两位小数'), findsOneWidget);
  });

  testWidgets('编辑交易：修改金额后列表实时更新', (tester) async {
    final store = await setupStore(tester);
    await seedAsync(tester, (s) async {
      await seedTransaction(s,
          amountCents: 1234,
          type: TransactionType.expense,
          categoryName: '餐饮',
          date: DateTime.now(),
          note: '待修改');
    }, store: store);
    await tester.pumpWidget(wrapWithStore(const TransactionsPage(), store));
    await tester.pump();

    expect(find.text('-12.34'), findsOneWidget);

    // 点击交易进入编辑
    await tester.tap(find.textContaining('待修改'));
    await tester.pumpAndSettle();
    expect(find.text('编辑交易'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '20');
    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await settleAfterMutation(tester);

    expect(find.text('-20.00'), findsOneWidget);
    expect(find.text('-12.34'), findsNothing);
  });

  testWidgets('删除交易：二次确认，取消不删除，确认后删除', (tester) async {
    final store = await setupStore(tester);
    await seedAsync(tester, (s) async {
      await seedTransaction(s,
          amountCents: 999,
          type: TransactionType.expense,
          categoryName: '交通',
          date: DateTime.now(),
          note: '将被删除');
    }, store: store);
    await tester.pumpWidget(wrapWithStore(const TransactionsPage(), store));
    await tester.pump();

    // 点击删除图标 → 出现确认对话框
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('删除交易'), findsOneWidget);
    expect(find.text('确定要删除这笔交易吗？删除后统计会立即更新，且无法恢复。'), findsOneWidget);

    // 取消：交易保留
    await tester.tap(find.widgetWithText(TextButton, '取消'));
    await tester.pumpAndSettle();
    expect(find.text('-9.99'), findsOneWidget);

    // 再次删除并确认
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await settleAfterMutation(tester);

    expect(find.text('-9.99'), findsNothing);
    expect(find.text('还没有交易记录\n点击右下角按钮开始记账'), findsOneWidget);
  });
}
