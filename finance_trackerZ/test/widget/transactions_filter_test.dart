import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/features/transactions/transactions_page.dart';
import '../helpers/test_helpers.dart';
import '../helpers/widget_harness.dart';

void main() {
  Future<void> seedAndPump(WidgetTester tester) async {
    final store = await setupStore(tester);
    final today = DateTime.now();
    await seedAsync(tester, (s) async {
      await seedTransaction(s,
          amountCents: 10000,
          type: TransactionType.income,
          categoryName: '工资',
          date: today,
          note: '本月工资');
      await seedTransaction(s,
          amountCents: 1234,
          type: TransactionType.expense,
          categoryName: '餐饮',
          date: today,
          note: '午餐');
      await seedTransaction(s,
          amountCents: 3000,
          type: TransactionType.expense,
          categoryName: '交通',
          date: today,
          note: '打车');
    }, store: store);
    await tester.pumpWidget(wrapWithStore(const TransactionsPage(), store));
    await tester.pump();
  }

  testWidgets('按收入/支出类型筛选', (tester) async {
    await seedAndPump(tester);
    expect(find.text('共 3 笔'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '收入'));
    await tester.pumpAndSettle();
    expect(find.text('共 1 笔'), findsOneWidget);
    expect(find.text('+100.00'), findsOneWidget);
    expect(find.text('-12.34'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, '支出'));
    await tester.pumpAndSettle();
    expect(find.text('共 2 笔'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, '全部'));
    await tester.pumpAndSettle();
    expect(find.text('共 3 笔'), findsOneWidget);
  });

  testWidgets('按备注关键词搜索', (tester) async {
    await seedAndPump(tester);

    await tester.enterText(find.byType(TextField).first, '午餐');
    await tester.pumpAndSettle();
    expect(find.text('共 1 笔'), findsOneWidget);
    expect(find.text('-12.34'), findsOneWidget);

    // 清空搜索恢复全部
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    expect(find.text('共 3 笔'), findsOneWidget);
  });

  testWidgets('筛选无结果时显示空状态并可清除筛选', (tester) async {
    await seedAndPump(tester);

    await tester.enterText(find.byType(TextField).first, '不存在关键词');
    await tester.pumpAndSettle();
    expect(find.text('没有符合筛选条件的交易'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '清除筛选'));
    await tester.pumpAndSettle();
    expect(find.text('共 3 笔'), findsOneWidget);
  });
}
