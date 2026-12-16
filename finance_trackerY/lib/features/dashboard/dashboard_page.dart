import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/money.dart';
import '../../core/date_utils.dart';
import '../../services/finance_service.dart';
import '../../state/category_store.dart';
import '../../state/transaction_store.dart';
import '../common/state_views.dart';
import '../transactions/transaction_form_page.dart';
import '../transactions/transaction_tile.dart';

/// Landing page: balance, this month's summary and recent transactions.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const _recentLimit = 5;

  @override
  Widget build(BuildContext context) {
    final txStore = context.watch<TransactionStore>();
    final categoryStore = context.watch<CategoryStore>();
    final finance = context.read<FinanceService>();

    if (txStore.loading || categoryStore.loading) {
      return const LoadingView();
    }
    if (txStore.error != null) {
      return ErrorView(
        message: 'Failed to load data: ${txStore.error}',
        onRetry: txStore.load,
      );
    }

    final month = MonthKey.fromDateTime(DateTime.now());
    final balance = finance.balance(txStore.transactions);
    final summary = finance.monthlySummary(txStore.transactions, month);
    final recent = finance.recent(txStore.transactions, _recentLimit);
    final categoryById = {
      for (final c in categoryStore.categories) c.id: c,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('dashboard-add-button'),
        heroTag: 'dashboard-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransactionFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Transaction'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing),
          children: [
            _BalanceCard(balanceCents: balance),
            const SizedBox(height: AppTheme.spacing),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Income (month)',
                    cents: summary.incomeCents,
                    color: AppTheme.incomeColor,
                    icon: Icons.arrow_upward,
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSmall),
                Expanded(
                  child: _SummaryCard(
                    title: 'Expense (month)',
                    cents: summary.expenseCents,
                    color: AppTheme.expenseColor,
                    icon: Icons.arrow_downward,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            _SummaryCard(
              title: 'Net (month)',
              cents: summary.netCents,
              color: summary.netCents >= 0
                  ? AppTheme.incomeColor
                  : AppTheme.expenseColor,
              icon: Icons.balance,
            ),
            const SizedBox(height: AppTheme.spacing),
            Text(
              'Recent Transactions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            if (recent.isEmpty)
              const EmptyState(
                key: Key('dashboard-empty'),
                icon: Icons.receipt_long,
                title: 'No transactions yet',
                message: 'Tap "Add Transaction" to record your first one.',
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final t in recent)
                      TransactionTile(
                        transaction: t,
                        category: categoryById[t.categoryId],
                      ),
                  ],
                ),
              ),
          ],
        ),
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
    final isPositive = balanceCents >= 0;
    return Card(
      key: const Key('balance-card'),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total Balance',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              MoneyCents.format(balanceCents),
              key: const Key('balance-amount'),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: isPositive
                    ? theme.colorScheme.onPrimaryContainer
                    : theme.colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.cents,
    required this.color,
    required this.icon,
  });

  final String title;
  final int cents;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              MoneyCents.format(cents),
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}