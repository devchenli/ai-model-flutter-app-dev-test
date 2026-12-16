import 'package:finance_tracker/app.dart';
import 'package:finance_tracker/models/transaction.dart';
import 'package:finance_tracker/state/finance_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'harness.dart';

void main() {
  testWidgets('dashboard shows loading state before data arrives',
      (tester) async {
    final store = FinanceStore(
      transactionRepository: InMemoryTransactionRepository(),
      categoryRepository: InMemoryCategoryRepository(),
    );
    await tester.pumpWidget(FinanceApp(store: store));
    // Still loading: no pumpAndSettle (progress indicator spins forever).
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('总余额'), findsNothing);

    // Let loading finish.
    await store.load();
    await tester.pumpAndSettle();
    expect(find.text('总余额'), findsOneWidget);
  });

  testWidgets('dashboard computes balance and month stats from real data',
      (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);

    // Balance: 5000.00 - 35.50 - 120.00 = 4844.50
    expect(find.text('总余额'), findsOneWidget);
    expect(find.text('¥4,844.50'), findsOneWidget);
    // Current month income / expense (all seeded data is this month).
    expect(find.text('本月收入'), findsOneWidget);
    expect(find.text('¥5,000.00'), findsOneWidget);
    expect(find.text('本月支出'), findsOneWidget);
    expect(find.text('¥155.50'), findsOneWidget);
    // Net: 5000.00 - 155.50 = 4844.50 shown with + prefix.
    expect(find.text('+¥4,844.50'), findsOneWidget);
  });

  testWidgets('dashboard lists recent transactions', (tester) async {
    final store = await seedStore();
    await pumpApp(tester, store);

    expect(find.text('最近交易'), findsOneWidget);
    expect(find.textContaining('咖啡店'), findsWidgets);
    expect(find.textContaining('12月工资'), findsWidgets);
    expect(find.text('+¥5,000.00'), findsOneWidget);
    expect(find.text('-¥35.50'), findsOneWidget);
  });

  testWidgets('dashboard shows empty state when there is no data',
      (tester) async {
    final store = await buildTestStore();
    await pumpApp(tester, store);

    expect(find.text('还没有交易记录'), findsOneWidget);
    expect(find.text('记一笔'), findsOneWidget);
    // Balance and both month cards all read ¥0.00.
    expect(find.text('¥0.00'), findsNWidgets(3));
  });

  testWidgets('dashboard error state offers retry', (tester) async {
    final repo = _AlwaysFailingRepo();
    final store = FinanceStore(
      transactionRepository: repo,
      categoryRepository: InMemoryCategoryRepository(),
    );
    await store.load();
    await pumpApp(tester, store);

    expect(find.text('加载失败'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);

    repo.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('总余额'), findsOneWidget);
  });
}

class _AlwaysFailingRepo extends InMemoryTransactionRepository {
  bool fail = true;

  @override
  Future<List<Transaction>> getAll() async {
    if (fail) throw Exception('boom');
    return super.getAll();
  }
}
