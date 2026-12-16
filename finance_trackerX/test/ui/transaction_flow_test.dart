import 'package:finance_tracker/models/transaction_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'harness.dart';

/// Covers the add / edit / delete flows for transactions, including the
/// delete confirmation dialog and live statistics updates.
void main() {
  testWidgets('adds a transaction from the dashboard quick action',
      (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();
    expect(find.text('新增交易'), findsOneWidget);

    // Enter amount.
    await tester.enterText(
      find.widgetWithText(TextFormField, '金额').first,
      '88.80',
    );
    // Pick category from the dropdown.
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('餐饮').last);
    await tester.pumpAndSettle();
    // Add a note.
    await tester.enterText(
      find.widgetWithText(TextFormField, '备注（可选）'),
      '测试备注',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    // Sheet closed, transaction visible with updated stats.
    expect(find.text('新增交易'), findsNothing);
    expect(find.textContaining('测试备注'), findsOneWidget);
    // -¥88.80 出现在：总余额、本月收支差额、交易行三处。
    expect(find.text('-¥88.80'), findsNWidgets(3));
    expect(find.text('¥88.80'), findsOneWidget); // 本月支出
    expect(store.filteredTransactions.length, 1);
    final saved = store.filteredTransactions.single;
    expect(saved.amountCents, 8880);
    expect(saved.type, TransactionType.expense);
    expect(saved.note, '测试备注');
  });

  testWidgets('form validates amount before saving', (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);

    await tester.tap(find.text('记一笔'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, '金额').first,
      '0',
    );
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('餐饮').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    // Still on the form with a validation error; nothing saved.
    expect(find.text('新增交易'), findsOneWidget);
    expect(find.text('金额必须大于 0'), findsWidgets);
    expect(store.filteredTransactions, isEmpty);
  });

  testWidgets('edits an existing transaction', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    // Open the 咖啡店 transaction for editing.
    await tester.tap(find.textContaining('咖啡店').first);
    await tester.pumpAndSettle();
    expect(find.text('编辑交易'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, '金额').first,
      '99.99',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '备注（可选）'),
      '咖啡店（改）',
    );
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('编辑交易'), findsNothing);
    expect(find.textContaining('咖啡店（改）'), findsOneWidget);
    expect(find.text('-¥99.99'), findsOneWidget);
    expect(store.filteredTransactions
        .firstWhere((t) => t.note == '咖啡店（改）')
        .amountCents, 9999);
  });

  testWidgets('delete requires confirmation and cancels safely',
      (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    // Swipe left on the 咖啡店 tile to trigger the delete prompt.
    await tester.drag(find.textContaining('咖啡店').first, const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('删除交易'), findsOneWidget);
    expect(find.textContaining('¥35.50'), findsWidgets);

    // Cancel keeps the transaction.
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('删除交易'), findsNothing);
    expect(find.textContaining('咖啡店'), findsWidgets);
    expect(store.filteredTransactions.length, 3);
  });

  testWidgets('confirming delete removes the transaction and updates stats',
      (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);
    await tapNav(tester, '交易');

    await tester.drag(find.textContaining('咖啡店').first, const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('咖啡店'), findsNothing);
    expect(store.filteredTransactions.length, 2);
    expect(store.balanceCents, 500000 - 12000);

    // Dashboard reflects the change.
    await tapNav(tester, '首页');
    expect(find.text('¥120.00'), findsOneWidget); // 本月支出
    expect(find.text('+¥4,880.00'), findsOneWidget); // 净差额
  });
}
