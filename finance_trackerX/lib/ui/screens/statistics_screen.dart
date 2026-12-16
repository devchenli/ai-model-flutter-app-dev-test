import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/finance_dates.dart';
import '../../core/money.dart';
import '../../domain/statistics.dart';
import '../../state/finance_store.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/summary_card.dart';

/// Month-over-month statistics: totals, expense category breakdown and a
/// 6-month trend chart. The viewed month can be changed with arrows.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FinanceStore>();
    if (store.status == FinanceStoreStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (store.status == FinanceStoreStatus.error) {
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
    }
    final stats = store.selectedMonthStats;
    final breakdown = store.selectedMonthExpenseBreakdown;
    final trend = store.sixMonthTrend;
    final now = DateTime.now();
    final isCurrentMonth =
        FinanceDates.firstDayOfMonth(now) == store.selectedMonth;

    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacing),
      children: [
        // Month selector.
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: '上个月',
                  onPressed: () => store.setSelectedMonth(
                    FinanceDates.addMonths(store.selectedMonth, -1),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  FinanceDates.monthLabel(store.selectedMonth),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  tooltip: isCurrentMonth ? '已经是当前月' : '下个月',
                  onPressed: isCurrentMonth
                      ? null
                      : () => store.setSelectedMonth(
                            FinanceDates.addMonths(store.selectedMonth, 1),
                          ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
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
        _SectionCard(
          title: '支出分类占比',
          child: breakdown.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: EmptyState(
                    icon: Icons.pie_chart_outline,
                    title: '本月暂无支出',
                  ),
                )
              : _ExpensePieChart(entries: breakdown),
        ),
        const SizedBox(height: AppTheme.spacing),
        _SectionCard(
          title: '近 6 个月收支趋势',
          child: _TrendChart(points: trend),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTheme.spacing),
            child,
          ],
        ),
      ),
    );
  }
}

/// Palette for pie slices; deterministic per index.
const _sliceColors = [
  Color(0xFF1A5C4C),
  Color(0xFFE08F2F),
  Color(0xFF3E7CB1),
  Color(0xFFC62828),
  Color(0xFF7E57C2),
  Color(0xFF26A69A),
  Color(0xFF8D6E63),
  Color(0xFFD4E157),
  Color(0xFFEC407A),
  Color(0xFF78909C),
];

class _ExpensePieChart extends StatelessWidget {
  const _ExpensePieChart({required this.entries});

  final List<CategoryBreakdownEntry> entries;

  @override
  Widget build(BuildContext context) {
    final total = entries.fold<int>(0, (sum, e) => sum + e.cents);
    // Show at most 9 slices; merge the remainder into "其他分类" so no
    // spending is hidden from the chart.
    const maxSlices = 9;
    final head = entries.take(maxSlices - 1).toList();
    final tail = entries.skip(maxSlices - 1).toList();
    final shown = <CategoryBreakdownEntry>[
      ...head,
      if (tail.isNotEmpty)
        CategoryBreakdownEntry(
          categoryId: -1,
          categoryName: '其他分类',
          cents: tail.fold<int>(0, (sum, e) => sum + e.cents),
        ),
    ];
    return SizedBox(
      height: 220,
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 40,
                sections: [
                  for (var i = 0; i < shown.length; i++)
                    PieChartSectionData(
                      value: shown[i].cents.toDouble(),
                      color: _sliceColors[i % _sliceColors.length],
                      radius: 52,
                      title: '${(shown[i].fractionOf(total) * 100).toStringAsFixed(0)}%',
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 132,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < shown.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _sliceColors[i % _sliceColors.length],
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              shown[i].categoryName,
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            Money.format(shown[i].cents),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.points});

  final List<({DateTime month, StatsResult totals})> points;

  @override
  Widget build(BuildContext context) {
    final maxCents = points.fold<int>(
      1,
      (max, p) =>
          p.totals.incomeCents > max ? p.totals.incomeCents : max,
    );
    final maxExpense = points.fold<int>(
      1,
      (max, p) =>
          p.totals.expenseCents > max ? p.totals.expenseCents : max,
    );
    final maxY = (maxCents > maxExpense ? maxCents : maxExpense).toDouble();
    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.15,
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barsSpace: 4,
                barRods: [
                  BarChartRodData(
                    toY: points[i].totals.incomeCents.toDouble(),
                    color: AppTheme.incomeColor,
                    width: 8,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  BarChartRodData(
                    toY: points[i].totals.expenseCents.toDouble(),
                    color: AppTheme.expenseColor,
                    width: 8,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 44,
                getTitlesWidget: (value, meta) {
                  if (value == 0) {
                    return const Text('0');
                  }
                  return Text(
                    _compactYuan(value),
                    style: const TextStyle(fontSize: 10),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      FinanceDates.shortMonthLabel(points[index].month),
                      style: const TextStyle(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _compactYuan(double cents) {
    final yuan = cents / 100;
    if (yuan >= 10000) {
      return '${(yuan / 10000).toStringAsFixed(1)}万';
    }
    return yuan.toStringAsFixed(0);
  }
}
