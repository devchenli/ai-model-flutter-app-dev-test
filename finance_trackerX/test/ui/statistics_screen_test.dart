import 'package:finance_tracker/core/finance_dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'harness.dart';

void main() {
  testWidgets('statistics screen shows month totals and expense breakdown',
      (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '统计');

    // Month selector shows the current month.
    expect(
      find.text(FinanceDates.monthLabel(DateTime.now())),
      findsOneWidget,
    );
    expect(find.text('支出分类占比'), findsOneWidget);
    expect(find.text('近 6 个月收支趋势'), findsOneWidget);

    // Legend is driven by real transaction data.
    expect(find.text('餐饮'), findsOneWidget);
    expect(find.text('¥35.50'), findsOneWidget);
    expect(find.text('交通'), findsOneWidget);
    expect(find.text('¥120.00'), findsOneWidget);
  });

  testWidgets('switching months recomputes statistics', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '统计');

    final currentLabel = FinanceDates.monthLabel(DateTime.now());
    expect(find.text(currentLabel), findsOneWidget);

    // Go to the previous month: no data there.
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    final previous =
        FinanceDates.addMonths(DateTime.now(), -1);
    expect(find.text(FinanceDates.monthLabel(previous)), findsOneWidget);
    expect(find.text(currentLabel), findsNothing);
    expect(find.text('本月暂无支出'), findsOneWidget);

    // Next arrow returns to the current month with data.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(find.text(currentLabel), findsOneWidget);
    expect(find.text('餐饮'), findsOneWidget);
  });

  testWidgets('statistics empty state for a fresh store', (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);
    await tapNav(tester, '统计');

    expect(find.text('本月暂无支出'), findsOneWidget);
    // 本月收入/支出卡片为 ¥0.00（差额卡片显示 +¥0.00）。
    expect(find.text('¥0.00'), findsNWidgets(2));
  });
}
