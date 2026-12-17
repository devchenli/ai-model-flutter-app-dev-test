import 'package:flutter_test/flutter_test.dart';

import 'package:finance_tracker/data/models.dart';
import 'package:finance_tracker/features/dashboard/dashboard_page.dart';
import '../helpers/test_helpers.dart';
import '../helpers/widget_harness.dart';

void main() {
  testWidgets('首页展示动态计算的总余额与本月收支', (tester) async {
    final store = await setupStore(tester);
    final today = DateTime.now();

    await seedAsync(tester, (s) async {
      await seedTransaction(s,
          amountCents: 1000000,
          type: TransactionType.income,
          categoryName: '工资',
          date: today,
          note: '月薪');
      await seedTransaction(s,
          amountCents: 250050,
          type: TransactionType.expense,
          categoryName: '住房',
          date: today,
          note: '房租');
      await seedTransaction(s,
          amountCents: 30000,
          type: TransactionType.expense,
          categoryName: '餐饮',
          date: today,
          note: '聚餐');
    }, store: store);

    await tester.pumpWidget(
        wrapWithStore(DashboardPage(onSeeAllTransactions: () {}), store));
    await tester.pump();

    // 总余额 = 10000.00 - 2500.50 - 300.00 = 7199.50
    expect(find.text('总余额'), findsOneWidget);
    expect(find.text('¥7,199.50'), findsOneWidget);

    // 本月收入 / 支出 / 差额
    expect(find.text('本月收入'), findsOneWidget);
    expect(find.text('¥10,000.00'), findsOneWidget);
    expect(find.text('本月支出'), findsOneWidget);
    expect(find.text('¥2,800.50'), findsOneWidget);
    // 本月差额 = 10000.00 - 2800.50 = 7199.50
    expect(find.text('+¥7,199.50'), findsOneWidget);

    // 最近交易展示了真实数据（副标题为「备注 · 日期」组合文本）
    expect(find.text('住房'), findsWidgets);
    expect(find.textContaining('月薪'), findsWidgets);
  });

  testWidgets('首页提供快速新增交易入口并能打开表单', (tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(
        wrapWithStore(DashboardPage(onSeeAllTransactions: () {}), store));
    await tester.pump();

    expect(find.text('记一笔'), findsOneWidget);
    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    expect(find.text('新增交易'), findsOneWidget);
  });

  testWidgets('无数据时首页显示空状态且统计为零', (tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(
        wrapWithStore(DashboardPage(onSeeAllTransactions: () {}), store));
    await tester.pump();

    expect(find.text('¥0.00'), findsWidgets);
    expect(find.text('还没有交易记录\n点击「记一笔」开始记账吧'), findsOneWidget);
  });

  testWidgets('新增交易后首页统计实时更新', (tester) async {
    final store = await setupStore(tester);
    await tester.pumpWidget(
        wrapWithStore(DashboardPage(onSeeAllTransactions: () {}), store));
    await tester.pump();

    expect(find.text('¥0.00'), findsWidgets);

    // 数据库操作是真实异步 I/O，在 runAsync 中执行。
    await seedAsync(tester, (s) async {
      await seedTransaction(s,
          amountCents: 5550,
          type: TransactionType.expense,
          categoryName: '交通',
          date: DateTime.now());
    }, store: store);

    // Store 通知监听者后 UI 应自动重建
    await tester.pump();
    // 本月支出 ¥55.50，差额 -¥55.50，总余额 ¥-55.50
    expect(find.text('¥55.50'), findsOneWidget);
    expect(find.text('-¥55.50'), findsOneWidget);
    expect(find.text('¥-55.50'), findsOneWidget);
  });
}
