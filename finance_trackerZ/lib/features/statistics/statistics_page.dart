import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../services/statistics_service.dart';
import '../../state/finance_store.dart';
import '../../widgets/common.dart';

/// 统计页：月度收支汇总、支出分类占比饼图、最近 6 个月趋势柱状图。
/// 支持前后切换月份查看历史数据。
class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  /// 当前查看月份（固定为该月 1 号）。
  late DateTime _anchor = DateTime.now();

  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _anchor.year == now.year && _anchor.month == now.month;
  }

  void _shiftMonth(int delta) {
    setState(() => _anchor = DateUtilsX.addMonths(_anchor, delta));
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

    final year = _anchor.year;
    final month = _anchor.month;
    final summary = store.monthSummary(year, month);
    final breakdown = store.expenseBreakdown(year, month);
    final trend = store.lastNMonths(_anchor, n: 6);
    final totalExpense = summary.expenseCents;

    return Scaffold(
      appBar: AppBar(title: const Text('统计')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        children: [
          _MonthSelector(
            label: DateUtilsX.formatMonthLabel(year, month),
            atCurrentMonth: _isCurrentMonth,
            onPrevious: () => _shiftMonth(-1),
            onNext: () => _shiftMonth(1),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _SummaryTile(
                  label: '收入',
                  cents: summary.incomeCents,
                  color: AppTheme.income,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _SummaryTile(
                  label: '支出',
                  cents: summary.expenseCents,
                  color: AppTheme.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingL),
          Text('支出分类占比', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.spacingM),
          if (breakdown.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppTheme.spacingL),
                child: EmptyState(
                  icon: Icons.pie_chart_outline,
                  message: '本月暂无支出数据',
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                child: Column(
                  children: [
                    SizedBox(
                      height: 200,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 44,
                          sections: _pieSections(breakdown, totalExpense),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingM),
                    for (final slice in breakdown)
                      _LegendRow(
                        color: _sliceColor(slice.category.id ?? -1),
                        name: slice.category.name,
                        cents: slice.cents,
                        percent: totalExpense == 0
                            ? 0
                            : slice.cents / totalExpense * 100,
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppTheme.spacingL),
          Text('最近 6 个月趋势', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.spacingM),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingM),
              child: Column(
                children: [
                  SizedBox(
                    height: 220,
                    child: _TrendChart(trend: trend),
                  ),
                  const SizedBox(height: AppTheme.spacingS),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _TrendLegend(color: AppTheme.income, label: '收入'),
                      SizedBox(width: AppTheme.spacingM),
                      _TrendLegend(color: AppTheme.expense, label: '支出'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacingL),
        ],
      ),
    );
  }

  static const _palette = <Color>[
    Color(0xFF00696F),
    Color(0xFFE57373),
    Color(0xFF64B5F6),
    Color(0xFFBA68C8),
    Color(0xFF4DB6AC),
    Color(0xFFFFB74D),
    Color(0xFFA1887F),
    Color(0xFF90A4AE),
    Color(0xFF7986CB),
    Color(0xFFD4E157),
  ];

  Color _sliceColor(int categoryId) =>
      _palette[(categoryId.abs()) % _palette.length];

  List<PieChartSectionData> _pieSections(
      List<CategorySlice> breakdown, int total) {
    return [
      for (var i = 0; i < breakdown.length; i++)
        PieChartSectionData(
          value: breakdown[i].cents.toDouble(),
          color: _sliceColor(breakdown[i].category.id ?? -1),
          radius: 56,
          title: total == 0
              ? ''
              : '${(breakdown[i].cents / total * 100).toStringAsFixed(0)}%',
          titleStyle: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
    ];
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.label,
    required this.atCurrentMonth,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final bool atCurrentMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton.filledTonal(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
          tooltip: '上一月',
        ),
        Text(label, style: Theme.of(context).textTheme.titleLarge),
        IconButton.filledTonal(
          onPressed: atCurrentMonth ? null : onNext,
          icon: const Icon(Icons.chevron_right),
          tooltip: '下一月',
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.cents,
    required this.color,
  });

  final String label;
  final int cents;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: AppTheme.spacingXS),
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

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.name,
    required this.cents,
    required this.percent,
  });

  final Color color;
  final String name;
  final int cents;
  final double percent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingXS),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(child: Text(name)),
          Text('${percent.toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: AppTheme.spacingM),
          Text('¥${Money.format(cents)}',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _TrendLegend extends StatelessWidget {
  const _TrendLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: AppTheme.spacingXS),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _TrendChart extends StatelessWidget {
  const _TrendChart({required this.trend});

  final List<MonthlySummary> trend;

  @override
  Widget build(BuildContext context) {
    // 以「元」为单位绘图（仅展示用途，不参与业务计算）。
    double toYuan(int cents) => cents / 100.0;

    final maxY = trend
        .expand((m) => [toYuan(m.incomeCents), toYuan(m.expenseCents)])
        .fold<double>(0, (a, b) => a > b ? a : b);
    final topY = maxY <= 0 ? 100.0 : maxY * 1.25;

    return BarChart(
      BarChartData(
        maxY: topY,
        alignment: BarChartAlignment.spaceAround,
        barGroups: [
          for (var i = 0; i < trend.length; i++)
            BarChartGroupData(
              x: i,
              barsSpace: 4,
              barRods: [
                BarChartRodData(
                  toY: toYuan(trend[i].incomeCents),
                  color: AppTheme.income,
                  width: 10,
                  borderRadius: BorderRadius.circular(3),
                ),
                BarChartRodData(
                  toY: toYuan(trend[i].expenseCents),
                  color: AppTheme.expense,
                  width: 10,
                  borderRadius: BorderRadius.circular(3),
                ),
              ],
            ),
        ],
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= trend.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${trend[index].month}月',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
