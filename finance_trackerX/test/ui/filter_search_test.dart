import 'package:finance_tracker/models/transaction_filter.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'harness.dart';

void main() {
  testWidgets('search filters transactions by note keyword',
      (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    expect(store.filteredTransactions.length, 3);

    await tester.enterText(find.byType(TextField).first, '咖啡');
    await tester.pumpAndSettle();

    expect(find.textContaining('咖啡店'), findsOneWidget);
    expect(find.textContaining('打车'), findsNothing);
    expect(find.textContaining('12月工资'), findsNothing);
    expect(store.filteredTransactions.length, 1);
  });

  testWidgets('search with no matches shows empty state', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    await tester.enterText(find.byType(TextField).first, '不存在');
    await tester.pumpAndSettle();

    expect(find.text('没有符合条件的交易'), findsOneWidget);
  });

  testWidgets('clear button resets the search', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    await tester.enterText(find.byType(TextField).first, '咖啡');
    await tester.pumpAndSettle();
    expect(store.filteredTransactions.length, 1);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(store.filteredTransactions.length, 3);
    expect(find.textContaining('咖啡店'), findsOneWidget);
  });

  testWidgets('filter sheet filters by type and category', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();
    expect(find.text('筛选交易'), findsOneWidget);

    // Choose 收入 type.
    await tester.tap(find.text('收入'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('应用'));
    await tester.pumpAndSettle();

    expect(store.filteredTransactions.length, 1);
    expect(store.filteredTransactions.single.type.name, 'income');
    expect(find.textContaining('类型：收入'), findsOneWidget);

    // Clear filter restores everything.
    await tester.tap(find.text('清除筛选'));
    await tester.pumpAndSettle();
    expect(store.filteredTransactions.length, 3);
  });

  testWidgets('date range filter narrows the list', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    // Add a transaction from last month, then filter to the current month.
    final now = DateTime.now();
    await store.addTransaction(
      amountCents: 6600,
      type: TransactionType.expense,
      categoryId: 3,
      date: DateTime(now.year, now.month - 1, 15),
      note: '上月支出',
    );
    expect(store.filteredTransactions.length, 4);

    store.setFilter(TransactionFilter(
      dateFrom: DateTime(now.year, now.month, 1),
      dateTo: now,
    ));
    await tester.pumpAndSettle();

    expect(store.filteredTransactions.length, 3);
    expect(find.textContaining('上月支出'), findsNothing);
    expect(find.textContaining('咖啡店'), findsOneWidget);
  });

  testWidgets('empty transactions tab shows empty state', (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    expect(find.text('还没有交易记录'), findsOneWidget);
    expect(find.text('点击右下角按钮新增一笔交易'), findsOneWidget);
  });
}
