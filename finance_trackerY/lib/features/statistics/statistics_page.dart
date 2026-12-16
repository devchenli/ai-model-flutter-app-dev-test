import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../data/models/transaction.dart';
import '../../services/finance_service.dart';
import '../../state/category_store.dart';
import '../../state/transaction_store.dart';
import '../common/state_views.dart';

final _monthLabelFormat = _MonthLabel();

/// Statistics for a selected month: summary, expense category pie chart
/// and a 6-month income/expense trend. All data comes from real
/// transactions via [FinanceService].
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  MonthKey _month = MonthKey.fromDateTime(DateTime.now());

  static const _trendMonths = 6;
  static const _palette = <Color>[
    Color(0xFF5C6BC0),
    Color(0xFF26A69A),
    Color(0xFFFFA726),
    Color(0xFFAB47BC),
    Color(0xFF42A5F5),
    Color(0xFFEF5350),
    Color(0xFF9CCC65),
    Color(0xFF8D6E63),
    Color(0xFFEC407A),
    Color(0xFF7E57C2),
  ];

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
        message: 'Failed to load statistics: ${txStore.error}',
        onRetry: txStore.load,
      );
    }

    final summary = finance.monthlySummary(txStore.transactions, _month);
    final expenseBreakdown = finance.breakdownByCategory(
      txStore.transactions,
      _month,
      TransactionType.expense,
      categoryStore.categories,
    );
    final trend = finance.monthlyTrend(
      txStore.transactions,
      _month,
      _trendMonths,
    );
    final hasAnyData = txStore.transactions.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: SafeArea(
        child: !hasAnyData
            ? const EmptyState(
                key: Key('statistics-empty'),
                icon: Icons.bar_chart,
                title: 'No data yet',
                message: 'Add transactions to see statistics.',
              )
            : ListView(
                padding: const EdgeInsets.all(AppTheme.spacing),
                children: [
                  _MonthSelector(
                    month: _month,
                    canGoNext: _month.compareTo(
                      MonthKey.fromDateTime(DateTime.now()),
                    ) <
                        0,
                    onPrevious: () =>
                        setState(() => _month = _month.previous),
                    onNext: () => setState(() => _month = _month.next),
                  ),
                  const SizedBox(height: AppTheme.spacing),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Income',
                          cents: summary.incomeCents,
                          color: AppTheme.incomeColor,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSmall),
                      Expanded(
                        child: _StatCard(
                          title: 'Expense',
                          cents: summary.expenseCents,
                          color: AppTheme.expenseColor,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSmall),
                      Expanded(
                        child: _StatCard(
                          title: 'Net',
                          cents: summary.netCents,
                          color: summary.netCents >= 0
                              ? AppTheme.incomeColor
                              : AppTheme.expenseColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacing),
                  Text(
                    'Expense by Category',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  if (expenseBreakdown.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(AppTheme.spacing),
                        child: Text('No expenses in this month.'),
                      ),
                    )
                  else
                    _ExpensePieChart(
                      breakdown: expenseBreakdown,
                      palette: _palette,
                    ),
                  const SizedBox(height: AppTheme.spacing),
                  Text(
                    'Last $_trendMonths Months Trend',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacing),
                      child: SizedBox(
                        height: 220,
                        child: _TrendChart(summaries: trend, month: _month),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final MonthKey month;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      IconButton(
        key: const Key('month-previous'),
        onPressed: onPrevious,
        icon: const Icon(Icons.chevron_left),
        tooltip: 'Previous month',
      ),
      Text(
        _monthLabelFormat.format(month),
        key: const Key('month-label'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      IconButton(
        key: const Key('month-next'),
        onPressed: canGoNext ? onNext : null,
        icon: const Icon(Icons.chevron_right),
        tooltip: 'Next month',
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.cents,
    required this.color,
  });

  final String title;
  final int cents;
  final Color color;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingSmall,
        vertical: AppTheme.spacing,
      ),
      child: Column(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            MoneyCents.format(cents),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    ),
  );
}

class _ExpensePieChart extends StatelessWidget {
  const _ExpensePieChart({required this.breakdown, required this.palette});

  final List<CategoryBreakdown> breakdown;
  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    final total = breakdown.fold<int>(0, (sum, b) => sum + b.cents);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          children: [
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    for (var i = 0; i < breakdown.length; i++)
                      PieChartSectionData(
                        value: breakdown[i].cents.toDouble(),
                        color: palette[i % palette.length],
                        title: '${(breakdown[i].share(total) * 100).toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        radius: 55,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTheme.spacing),
            for (var i = 0; i < breakdown.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppTheme.spacingSmall / 2,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: palette[i % palette.length],
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingSmall),
                    Expanded(
                      child: Text(breakdown[i].category.name),
                    ),
                    Text(
                      MoneyCents.format(breakdown[i].cents),
                      style: const TextStyle(fontWeight: FontWeight.w600),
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

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.summaries, required this.month});

  final List<PeriodSummary> summaries;
  final MonthKey month;

  @override
  Widget build(BuildContext context) {
    // summaries are oldest→newest; last entry corresponds to [month].
    final months = <MonthKey>[];
    var m = month;
    for (var i = 0; i < summaries.length; i++) {
      months.insert(0, m);
      m = m.previous;
    }
    final maxValue = summaries.fold<int>(
      0,
      (max, s) => s.incomeCents > max
          ? s.incomeCents
          : (s.expenseCents > max ? s.expenseCents : max),
    );
    final maxY = maxValue == 0 ? 100.0 : maxValue / 100 * 1.2;
    return BarChart(
      BarChartData(
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (value, meta) => Text(
                value == 0 ? '0' : '¥${value.toStringAsFixed(0)}',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= months.length) {
                  return const SizedBox.shrink();
                }
                final target = months[index];
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${target.month}/${target.year % 100}',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < summaries.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: summaries[i].incomeCents / 100,
                  color: AppTheme.incomeColor,
                  width: 10,
                  borderRadius: BorderRadius.circular(2),
                ),
                BarChartRodData(
                  toY: summaries[i].expenseCents / 100,
                  color: AppTheme.expenseColor,
                  width: 10,
                  borderRadius: BorderRadius.circular(2),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MonthLabel {
  static const _names = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  String format(MonthKey month) => '${_names[month.month - 1]} ${month.year}';
}