import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../services/statistics_service.dart';
import '../../state/finance_store.dart';
import '../../widgets/common.dart';
import '../transactions/transaction_form_page.dart';
import '../transactions/widgets/transaction_tile.dart';

/// 首页 Dashboard：总余额、本月收支、最近交易、快速新增入口。
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.onSeeAllTransactions});

  final VoidCallback onSeeAllTransactions;

  Future<void> _openForm(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const TransactionFormPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();

    if (store.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (store.error != null) {
      return Scaffold(
        body: ErrorState(message: store.error!, onRetry: store.load),
      );
    }

    final now = DateTime.now();
    final summary = store.monthSummary(now.year, now.month);
    final recent = store.recent(count: 5);
    final categoryById = store.categoryById;

    return Scaffold(
      appBar: AppBar(title: const Text('总览')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('记一笔'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        children: [
          _BalanceCard(balanceCents: store.totalBalanceCents),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: '本月收入',
                  cents: summary.incomeCents,
                  color: AppTheme.income,
                  icon: Icons.arrow_upward,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _StatCard(
                  label: '本月支出',
                  cents: summary.expenseCents,
                  color: AppTheme.expense,
                  icon: Icons.arrow_downward,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          _NetCard(summary: summary),
          const SizedBox(height: AppTheme.spacingL),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('最近交易', style: Theme.of(context).textTheme.titleMedium),
              TextButton(
                onPressed: onSeeAllTransactions,
                child: const Text('查看全部'),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          if (recent.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppTheme.spacingL),
                child: EmptyState(
                  icon: Icons.receipt_long,
                  message: '还没有交易记录\n点击「记一笔」开始记账吧',
                ),
              ),
            )
          else
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < recent.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    TransactionTile(
                      transaction: recent[i],
                      category: categoryById[recent[i].categoryId],
                      showDivider: false,
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 80), // 给 FAB 留出空间
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balanceCents});

  final int balanceCents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppTheme.spacingL),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.primary.withValues(alpha: 0.75),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '总余额',
              style:
                  theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              '¥${Money.format(balanceCents)}',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.cents,
    required this.color,
    required this.icon,
  });

  final String label;
  final int cents;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: AppTheme.spacingXS),
                Text(label,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: AppTheme.spacingS),
            FittedBox(
              child: Text(
                '¥${Money.format(cents)}',
                style: theme.textTheme.titleLarge
                    ?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NetCard extends StatelessWidget {
  const _NetCard({required this.summary});

  final MonthlySummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPositive = summary.netCents >= 0;
    final monthLabel = DateUtilsX.formatMonthLabel(summary.year, summary.month);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('$monthLabel 收支差额', style: theme.textTheme.bodyMedium),
            Text(
              '${isPositive ? '+' : '-'}¥${Money.format(summary.netCents.abs())}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: isPositive ? AppTheme.income : AppTheme.expense,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
