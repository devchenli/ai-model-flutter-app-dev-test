import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/date_utils.dart';
import '../../data/models.dart';
import '../../services/transaction_filter.dart';
import '../../state/finance_store.dart';
import '../../widgets/common.dart';
import 'transaction_form_page.dart';
import 'widgets/transaction_tile.dart';

/// 交易管理页：列表 + 类型/分类/日期范围/关键词筛选 + 编辑/删除。
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  TransactionFilter _filter = const TransactionFilter();
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyFilter(TransactionFilter filter) {
    setState(() => _filter = filter);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5, 12, 31),
      initialDateRange: _filter.startDate != null && _filter.endDate != null
          ? DateTimeRange(start: _filter.startDate!, end: _filter.endDate!)
          : null,
    );
    if (range == null) return;
    _applyFilter(_filter.copyWith(
      startDate: range.start,
      endDate: range.end,
    ));
  }

  Future<void> _openForm({TransactionEntry? initial}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TransactionFormPage(initial: initial),
      ),
    );
  }

  Future<void> _confirmDelete(TransactionEntry transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除交易'),
        content: const Text('确定要删除这笔交易吗？删除后统计会立即更新，且无法恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final store = context.read<FinanceStore>();
    try {
      await store.deleteTransaction(transaction.id!);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('交易已删除')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('删除失败：$e')));
      }
    }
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

    final filtered = filterTransactions(store.transactions, _filter);
    final categoryById = store.categoryById;

    return Scaffold(
      appBar: AppBar(title: const Text('交易')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppTheme.spacingM, 0, AppTheme.spacingM, AppTheme.spacingS),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜索备注关键词',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _filter.keyword.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilter(_filter.copyWith(keyword: ''));
                        },
                      ),
              ),
              onChanged: (value) =>
                  _applyFilter(_filter.copyWith(keyword: value)),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding:
                  const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
              children: [
                _FilterChip(
                  label: '全部',
                  selected: _filter.type == null,
                  onSelected: (_) =>
                      _applyFilter(_filter.copyWith(clearType: true)),
                ),
                const SizedBox(width: AppTheme.spacingS),
                _FilterChip(
                  label: '收入',
                  selected: _filter.type == TransactionType.income,
                  onSelected: (_) => _applyFilter(
                      _filter.copyWith(type: TransactionType.income)),
                ),
                const SizedBox(width: AppTheme.spacingS),
                _FilterChip(
                  label: '支出',
                  selected: _filter.type == TransactionType.expense,
                  onSelected: (_) => _applyFilter(
                      _filter.copyWith(type: TransactionType.expense)),
                ),
                const SizedBox(width: AppTheme.spacingS),
                _CategoryFilterChip(
                  value: _filter.categoryId,
                  categories: store.categories,
                  onSelected: (id) => _applyFilter(_filter.copyWith(
                    categoryId: id,
                    clearCategory: id == null,
                  )),
                ),
                const SizedBox(width: AppTheme.spacingS),
                _DateRangeChip(
                  start: _filter.startDate,
                  end: _filter.endDate,
                  onTap: _pickDateRange,
                  onClear: () => _applyFilter(
                    _filter.copyWith(clearStart: true, clearEnd: true),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingM, vertical: AppTheme.spacingS),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('共 ${filtered.length} 笔',
                    style: Theme.of(context).textTheme.bodySmall),
                if (!_filter.isIdle)
                  TextButton.icon(
                    icon: const Icon(Icons.filter_alt_off, size: 18),
                    label: const Text('清除筛选'),
                    onPressed: () {
                      _searchController.clear();
                      _applyFilter(const TransactionFilter());
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon:
                        _filter.isIdle ? Icons.receipt_long : Icons.search_off,
                    message:
                        _filter.isIdle ? '还没有交易记录\n点击右下角按钮开始记账' : '没有符合筛选条件的交易',
                    action: _filter.isIdle
                        ? null
                        : FilledButton.tonal(
                            onPressed: () {
                              _searchController.clear();
                              _applyFilter(const TransactionFilter());
                            },
                            child: const Text('清除筛选'),
                          ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final t = filtered[index];
                      return TransactionTile(
                        transaction: t,
                        category: categoryById[t.categoryId],
                        onTap: () => _openForm(initial: t),
                        onDelete: () => _confirmDelete(t),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  const _CategoryFilterChip({
    required this.value,
    required this.categories,
    required this.onSelected,
  });

  final int? value;
  final List<Category> categories;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    String label;
    if (value == null) {
      label = '全部分类';
    } else {
      final match = categories.where((c) => c.id == value).toList();
      label = match.isEmpty ? '分类?' : match.first.name;
    }
    return PopupMenuButton<int?>(
      initialValue: value,
      onSelected: onSelected,
      itemBuilder: (context) => [
        const PopupMenuItem<int?>(value: null, child: Text('全部分类')),
        for (final c in categories)
          PopupMenuItem<int?>(
            value: c.id,
            child: Text(
                '${c.type == TransactionType.income ? '[收] ' : '[支] '}${c.name}'),
          ),
      ],
      child: Chip(
        label: Text(label),
        avatar: const Icon(Icons.category_outlined, size: 18),
        backgroundColor: value != null
            ? Theme.of(context).colorScheme.secondaryContainer
            : null,
      ),
    );
  }
}

class _DateRangeChip extends StatelessWidget {
  const _DateRangeChip({
    required this.start,
    required this.end,
    required this.onTap,
    required this.onClear,
  });

  final DateTime? start;
  final DateTime? end;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final active = start != null || end != null;
    final label = active
        ? '${DateUtilsX.formatDate(start ?? end!)} ~ '
            '${DateUtilsX.formatDate(end ?? start!)}'
        : '日期范围';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ActionChip(
          avatar: const Icon(Icons.date_range, size: 18),
          label: Text(label),
          backgroundColor:
              active ? Theme.of(context).colorScheme.secondaryContainer : null,
          onPressed: onTap,
        ),
        if (active)
          Padding(
            padding: const EdgeInsets.only(left: AppTheme.spacingXS),
            child: IconButton(
              icon: const Icon(Icons.close, size: 18),
              tooltip: '清除日期筛选',
              visualDensity: VisualDensity.compact,
              onPressed: onClear,
            ),
          ),
      ],
    );
  }
}
