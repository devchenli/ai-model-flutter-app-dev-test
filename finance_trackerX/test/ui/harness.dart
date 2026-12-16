import 'package:finance_tracker/app.dart';
import 'package:finance_tracker/models/transaction_type.dart';
import 'package:finance_tracker/state/finance_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

/// Seeds the test store with a few transactions and returns it.
Future<FinanceStore> seedStore() async {
  final store = await buildTestStore();
  final now = DateTime.now();
  await store.addTransaction(
    amountCents: 500000, // ¥5,000.00
    type: TransactionType.income,
    categoryId: 8, // 工资
    date: now,
    note: '12月工资',
  );
  await store.addTransaction(
    amountCents: 3550, // ¥35.50
    type: TransactionType.expense,
    categoryId: 1, // 餐饮
    date: now,
    note: '咖啡店',
  );
  await store.addTransaction(
    amountCents: 12000, // ¥120.00
    type: TransactionType.expense,
    categoryId: 2, // 交通
    date: now.subtract(const Duration(days: 1)),
    note: '打车',
  );
  return store;
}

/// Pumps the full app with [store] and settles animations.
///
/// Uses a tall virtual surface so that below-the-fold content in scrollable
/// lists is built and can be found by finders.
Future<void> pumpApp(WidgetTester tester, FinanceStore store) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(FinanceApp(store: store));
  await tester.pumpAndSettle();
}

/// Taps a bottom navigation destination by its label.
Future<void> tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}
