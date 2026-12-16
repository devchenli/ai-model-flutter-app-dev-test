import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'features/categories/categories_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/statistics/statistics_page.dart';
import 'features/transactions/transactions_page.dart';
import 'services/finance_service.dart';
import 'state/category_store.dart';
import 'state/transaction_store.dart';

/// Root widget: provides stores and service, hosts the bottom
/// navigation shell. Accepting stores as constructor parameters keeps
/// the app fully testable with in-memory repositories.
class FinanceApp extends StatefulWidget {
  const FinanceApp({
    super.key,
    required this.transactionStore,
    required this.categoryStore,
  });

  final TransactionStore transactionStore;
  final CategoryStore categoryStore;

  @override
  State<FinanceApp> createState() => _FinanceAppState();
}

class _FinanceAppState extends State<FinanceApp> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    widget.transactionStore.load();
    widget.categoryStore.load();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<CategoryStore>.value(
          value: widget.categoryStore,
        ),
        ChangeNotifierProvider<TransactionStore>.value(
          value: widget.transactionStore,
        ),
        Provider<FinanceService>(create: (_) => const FinanceService()),
      ],
      child: MaterialApp(
        title: 'Finance Tracker',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: Scaffold(
          body: IndexedStack(
            index: _tabIndex,
            children: const [
              DashboardPage(),
              TransactionsPage(),
              StatisticsPage(),
              CategoriesPage(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            onDestinationSelected: (index) =>
                setState(() => _tabIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Transactions',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'Statistics',
              ),
              NavigationDestination(
                icon: Icon(Icons.category_outlined),
                selectedIcon: Icon(Icons.category),
                label: 'Categories',
              ),
            ],
          ),
        ),
      ),
    );
  }
}