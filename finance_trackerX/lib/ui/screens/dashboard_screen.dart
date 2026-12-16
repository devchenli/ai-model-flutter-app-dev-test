import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../state/finance_store.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_tile.dart';

/// Home dashboard: balance, current-month summary and recent transactions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    switch (store.status) {
      case FinanceStoreStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case FinanceStoreStatus.error:
        return EmptyState(
          icon: Icons.error_outline,
          title: '加载失败',
          message: store.errorMessage,
          action: FilledButton.icon(
            onPressed: store.load,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        );
      case FinanceStoreStatus.ready:
        return _DashboardBody(
          store: store,
          onAddPressed: onAddPressed,
        );
    }
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({required this.store, required this.onAddPressed});

  final FinanceStore store;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final stats = store.currentMonthStats;
    final recent = store.recentTransactions(limit: 8);
    return RefreshIndicator(
      onRefresh: store.load,
      child: ListView(
        padding: const EdgeInsets.all(AppTheme.spacing),
        children: [
          SummaryCard(
            label: '总余额',
            cents: store.balanceCents,
            large: true,
          ),
          const SizedBox(height: AppTheme.spacing),
          Row(
            children: [
              Expanded(
                child: SummaryCard(
                  label: '本月收入',
                  cents: stats.incomeCents,
                  color: AppTheme.incomeColor,
                ),
              ),
              const SizedBox(width: AppTheme.spacing),
              Expanded(
                child: SummaryCard(
                  label: '本月支出',
                  cents: stats.expenseCents,
                  color: AppTheme.expenseColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacing),
          Card(
            child: ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('本月收支差额'),
              trailing: Text(
                '${stats.netCents >= 0 ? '+' : '-'}'
                '${Money.format(stats.netCents.abs())}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: stats.netCents >= 0
                      ? AppTheme.incomeColor
                      : AppTheme.expenseColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacing),
          FilledButton.icon(
            onPressed: onAddPressed,
            icon: const Icon(Icons.add),
            label: const Text('记一笔'),
          ),
          const SizedBox(height: AppTheme.spacing),
          Text(
            '最近交易',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTheme.spacing / 2),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: EmptyState(
                icon: Icons.inbox_outlined,
                title: '还没有交易记录',
                message: '点击「记一笔」开始记录你的第一笔收支',
              ),
            )
          else
            ...recent.map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TransactionTile(
                    transaction: t,
                    categoryName:
                        store.categoryById(t.categoryId)?.name ?? '未知分类',
                  ),
                )),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
