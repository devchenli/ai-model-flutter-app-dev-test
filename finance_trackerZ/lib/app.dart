import 'package:material_ui/material_ui.dart';

import 'features/categories/categories_page.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/statistics/statistics_page.dart';
import 'features/transactions/transactions_page.dart';

/// 应用外壳：底部导航（Dashboard / 交易 / 统计 / 分类），
/// 使用 IndexedStack 保持各页面状态。主题与本地化在 main.dart 中配置。
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardPage(
            onSeeAllTransactions: () => setState(() => _index = 1),
          ),
          const TransactionsPage(),
          const StatisticsPage(),
          const CategoriesPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: '总览',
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
