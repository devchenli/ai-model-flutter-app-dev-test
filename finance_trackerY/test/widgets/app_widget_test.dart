import 'package:finance_tracker/app.dart';
import 'package:finance_tracker/data/models/category.dart';
import 'package:finance_tracker/data/models/transaction.dart';
import 'package:finance_tracker/data/repositories/in_memory_repositories.dart';
import 'package:finance_tracker/state/category_store.dart';
import 'package:finance_tracker/state/transaction_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// Fixed test categories.
const food = Category(id: 1, name: 'Food', type: TransactionType.expense, isDefault: true);
const transport = Category(id: 2, name: 'Transport', type: TransactionType.expense, isDefault: true);
const salary = Category(id: 3, name: 'Salary', type: TransactionType.income, isDefault: true);

Transaction tx({
  int? id,
  required int amountCents,
  required TransactionType type,
  required int categoryId,
  required DateTime date,
  String? note,
}) =>
    Transaction(
      id: id,
      amountCents: amountCents,
      type: type,
      categoryId: categoryId,
      date: date,
      note: note,
    );

/// Pumps [FinanceApp] with in-memory repositories preloaded with data.
Future<void> pumpApp(
  WidgetTester tester, {
  List<Transaction> transactions = const [],
  List<Category> categories = const [food, transport, salary],
}) async {
  final txRepo = InMemoryTransactionRepository(transactions);
  final catRepo = InMemoryCategoryRepository(categories);
  final txStore = TransactionStore(txRepo);
  await tester.pumpWidget(
    FinanceApp(
      transactionStore: txStore,
      categoryStore: CategoryStore(
        catRepo,
        txRepo,
        onTransactionsChanged: txStore.refresh,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime.now();
  final thisMonth = DateTime(now.year, now.month, 1, 12);

  group('Dashboard', () {
    testWidgets('shows totals computed from real transactions', (WidgetTester tester) async {
      await pumpApp(
        tester,
        transactions: [
          tx(id: 1, amountCents: 50000, type: TransactionType.income, categoryId: 3, date: thisMonth, note: 'Salary'),
          tx(id: 2, amountCents: 20000, type: TransactionType.expense, categoryId: 1, date: thisMonth, note: 'Groceries'),
          tx(id: 3, amountCents: 3000, type: TransactionType.expense, categoryId: 2, date: thisMonth),
          tx(id: 4, amountCents: 1000, type: TransactionType.expense, categoryId: 1, date: DateTime(2026, 1, 15)),
        ],
      );

      // Balance across all months: 50000 - 20000 - 3000 - 1000 = 26000.
      expect(find.text('¥260.00').hitTestable(), findsOneWidget);
      // This month: income 50000, expense 23000, net 27000.
      expect(find.text('¥500.00').hitTestable(), findsOneWidget);
      expect(find.text('¥230.00').hitTestable(), findsOneWidget);
      expect(find.text('¥270.00').hitTestable(), findsOneWidget);
      // Recent transactions are listed.
      expect(find.textContaining('Groceries'), findsWidgets);
    });

    testWidgets('shows empty state when there are no transactions', (WidgetTester tester) async {
      await pumpApp(tester);
      expect(find.text('No transactions yet'), findsWidgets);
      expect(find.text('¥0.00'), findsWidgets);
    });

    testWidgets('stats update after adding a transaction from the dashboard', (WidgetTester tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('dashboard-add-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('amount-field')),
        '80.25',
      );
      await tester.tap(find.byKey(const Key('category-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-button')));
      await tester.pumpAndSettle();

      // Back on the dashboard: balance and net are -80.25, expense is 80.25.
      expect(find.text('-¥80.25'), findsWidgets);
      expect(find.text('¥80.25').hitTestable(), findsOneWidget);
    });
  });

  group('Transactions CRUD', () {
    testWidgets('adds a transaction through the form', (WidgetTester tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Transactions');

      await tester.tap(find.byKey(const Key('transactions-add-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('amount-field')),
        '12.34',
      );
      await tester.tap(find.byKey(const Key('category-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transport').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('note-field')),
        'Bus to work',
      );
      await tester.tap(find.byKey(const Key('save-button')));
      await tester.pumpAndSettle();

      // Expense tiles are prefixed with '-'.
      expect(find.text('-¥12.34').hitTestable(), findsOneWidget);
      expect(find.textContaining('Bus to work'), findsWidgets);
    });

    testWidgets('form validation rejects invalid amounts', (WidgetTester tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Transactions');
      await tester.tap(find.byKey(const Key('transactions-add-button')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('amount-field')), '0');
      await tester.tap(find.byKey(const Key('category-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save-button')));
      await tester.pumpAndSettle();

      // Still on the form; nothing was saved.
      expect(find.text('New Transaction'), findsOneWidget);
      expect(find.text('Amount must be greater than 0.'), findsWidgets);
    });

    testWidgets('edits an existing transaction', (WidgetTester tester) async {
      await pumpApp(
        tester,
        transactions: [
          tx(id: 1, amountCents: 10000, type: TransactionType.expense, categoryId: 1, date: thisMonth, note: 'Lunch'),
        ],
      );
      await openTab(tester, 'Transactions');

      await tester.tap(find.textContaining('Lunch').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Edit Transaction'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('amount-field')),
        '15.00',
      );
      await tester.tap(find.byKey(const Key('save-button')));
      await tester.pumpAndSettle();

      expect(find.text('-¥15.00').hitTestable(), findsOneWidget);
      expect(find.text('-¥100.00').hitTestable(), findsNothing);
    });

    testWidgets('deletes a transaction only after confirmation', (WidgetTester tester) async {
      await pumpApp(
        tester,
        transactions: [
          tx(id: 1, amountCents: 10000, type: TransactionType.expense, categoryId: 1, date: thisMonth, note: 'Lunch'),
        ],
      );
      await openTab(tester, 'Transactions');

      // Tap delete -> confirmation dialog appears.
      await tester.tap(find.byKey(const Key('delete-1')));
      await tester.pumpAndSettle();
      expect(find.text('Delete transaction?'), findsOneWidget);

      // Cancel keeps the transaction.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('-¥100.00').hitTestable(), findsOneWidget);

      // Confirm removes it.
      await tester.tap(find.byKey(const Key('delete-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-delete')));
      await tester.pumpAndSettle();
      expect(find.text('-¥100.00').hitTestable(), findsNothing);
      expect(find.text('No transactions yet'), findsWidgets);
    });
  });

  group('Filtering and search', () {
    Future<void> pumpSeeded(WidgetTester tester) => pumpApp(
      tester,
      transactions: [
        tx(id: 1, amountCents: 3000, type: TransactionType.expense, categoryId: 1, date: thisMonth, note: 'Coffee'),
        tx(id: 2, amountCents: 7000, type: TransactionType.expense, categoryId: 2, date: thisMonth, note: 'Taxi'),
        tx(id: 3, amountCents: 90000, type: TransactionType.income, categoryId: 3, date: thisMonth, note: 'Bonus'),
      ],
    );

    testWidgets('search filters by note keyword', (WidgetTester tester) async {
      await pumpSeeded(tester);
      await openTab(tester, 'Transactions');

      await tester.enterText(find.byKey(const Key('search-field')), 'taxi');
      await tester.pumpAndSettle();

      expect(find.text('-¥70.00').hitTestable(), findsOneWidget);
      expect(find.text('-¥30.00').hitTestable(), findsNothing);
      expect(find.text('+¥900.00').hitTestable(), findsNothing);
    });

    testWidgets('type chips filter income vs expense', (WidgetTester tester) async {
      await pumpSeeded(tester);
      await openTab(tester, 'Transactions');

      await tester.tap(find.descendant(
        of: find.byType(ChoiceChip),
        matching: find.text('Income'),
      ));
      await tester.pumpAndSettle();
      expect(find.text('+¥900.00').hitTestable(), findsOneWidget);
      expect(find.text('-¥30.00').hitTestable(), findsNothing);
      expect(find.text('-¥70.00').hitTestable(), findsNothing);
    });

    testWidgets('category filter narrows the list', (WidgetTester tester) async {
      await pumpSeeded(tester);
      await openTab(tester, 'Transactions');

      await tester.tap(find.byKey(const Key('filter-category')));
      await tester.pumpAndSettle();
      // Filter dropdown items are prefixed with a type arrow.
      await tester.tap(find.text('↓ Food').last);
      await tester.pumpAndSettle();

      expect(find.text('-¥30.00').hitTestable(), findsOneWidget);
      expect(find.text('-¥70.00').hitTestable(), findsNothing);
      expect(find.text('+¥900.00').hitTestable(), findsNothing);
    });

    testWidgets('shows empty state when filters match nothing', (WidgetTester tester) async {
      await pumpSeeded(tester);
      await openTab(tester, 'Transactions');

      await tester.enterText(find.byKey(const Key('search-field')), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
    });
  });

  group('Statistics page', () {
    testWidgets('renders month summary from real data', (WidgetTester tester) async {
      await pumpApp(
        tester,
        transactions: [
          tx(id: 1, amountCents: 50000, type: TransactionType.income, categoryId: 3, date: thisMonth),
          tx(id: 2, amountCents: 20000, type: TransactionType.expense, categoryId: 1, date: thisMonth),
          tx(id: 3, amountCents: 3000, type: TransactionType.expense, categoryId: 2, date: thisMonth),
        ],
      );
      await openTab(tester, 'Statistics');

      // Summary cards for the current month.
      expect(find.text('¥500.00').hitTestable(), findsOneWidget);
      expect(find.text('¥230.00').hitTestable(), findsOneWidget);
      expect(find.text('¥270.00').hitTestable(), findsOneWidget);
      // Expense breakdown legend includes both categories.
      expect(find.text('Food'), findsWidgets);
      expect(find.text('Transport'), findsWidgets);
    });

    testWidgets('shows empty state with no data', (WidgetTester tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Statistics');
      expect(find.text('No data yet'), findsOneWidget);
    });
  });

  group('Categories page', () {
    testWidgets('lists default categories and adds a custom one', (WidgetTester tester) async {
      await pumpApp(tester);
      await openTab(tester, 'Categories');

      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);

      await tester.tap(find.byKey(const Key('categories-add-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('new-category-name')),
        'Pets',
      );
      await tester.tap(find.byKey(const Key('new-category-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Pets'), findsOneWidget);
    });

    testWidgets('deleting a custom category in use moves transactions to Uncategorized', (WidgetTester tester) async {
      final txRepo = InMemoryTransactionRepository([
        tx(id: 1, amountCents: 1000, type: TransactionType.expense, categoryId: 4, date: thisMonth),
      ]);
      final catRepo = InMemoryCategoryRepository([
        food,
        transport,
        salary,
        const Category(id: 4, name: 'Games', type: TransactionType.expense),
      ]);
      final txStore = TransactionStore(txRepo);
      await tester.pumpWidget(
        FinanceApp(
          transactionStore: txStore,
          categoryStore: CategoryStore(
            catRepo,
            txRepo,
            onTransactionsChanged: txStore.refresh,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openTab(tester, 'Categories');

      await tester.tap(find.byKey(const Key('delete-4')));
      await tester.pumpAndSettle();
      expect(find.textContaining('moved to "Uncategorized"'), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-category-confirm')));
      await tester.pumpAndSettle();

      expect(find.text('Games'), findsNothing);
      expect(find.text('Uncategorized').hitTestable(), findsOneWidget);

      // The transaction still exists and shows the fallback category.
      await openTab(tester, 'Transactions');
      expect(find.text('-¥10.00').hitTestable(), findsOneWidget);
      expect(find.text('Uncategorized'), findsWidgets);
    });
  });
}