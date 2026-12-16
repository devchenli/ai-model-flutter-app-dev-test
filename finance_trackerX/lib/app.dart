import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'state/finance_store.dart';
import 'ui/screens/categories_screen.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/statistics_screen.dart';
import 'ui/screens/transactions_screen.dart';
import 'ui/theme.dart';
import 'ui/widgets/transaction_form_sheet.dart';

/// Root widget: provides the store and hosts bottom navigation.
class FinanceApp extends StatelessWidget {
  const FinanceApp({super.key, required this.store});

  final FinanceStore store;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FinanceStore>.value(
      value: store,
      child: MaterialApp(
        title: '个人记账',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const _HomeShell(),
      ),
    );
  }
}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;

  static const _titles = ['首页', '交易记录', '统计', '分类'];

  void _openAddTransaction() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const TransactionFormSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onAddPressed: _openAddTransaction),
      const TransactionsScreen(),
      const StatisticsScreen(),
      const CategoriesScreen(),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      body: pages[_index],
      floatingActionButton: _index == 1
          ? FloatingActionButton(
              onPressed: _openAddTransaction,
              tooltip: '新增交易',
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: '首页',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: '交易',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: '统计',
          ),
          NavigationDestination(
            icon: Icon(Icons.category_outlined),
            selectedIcon: Icon(Icons.category),
            label: '分类',
          ),
        ],
      ),
    );
  }
}
