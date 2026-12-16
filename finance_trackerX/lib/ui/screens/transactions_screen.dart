import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../models/category.dart';
import '../../models/transaction.dart';
import '../../models/transaction_filter.dart';
import '../../models/transaction_type.dart';
import '../../state/finance_store.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/transaction_form_sheet.dart';
import '../widgets/transaction_tile.dart';

/// Transaction list with filtering, search, edit and delete.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text =
        context.read<FinanceStore>().filter.query ?? '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  FinanceStore get _store => context.read<FinanceStore>();

  void _openEditor([Transaction? transaction]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TransactionFormSheet(transaction: transaction),
    );
  }

  Future<void> _confirmDelete(Transaction t) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除交易'),
        content: Text(
          '确定要删除这笔 ${t.type.label} ${Money.format(t.amountCents)} 吗？'
          '删除后无法恢复。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.expenseColor,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final deleted = await _store.deleteTransaction(t.id);
      if (!deleted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('删除失败：交易不存在')),
        );
      }
    }
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(store: _store),
    );
  }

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
    final transactions = store.filteredTransactions;
    final filter = store.filter;
    final hasFilter = !filter.isEmpty;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTheme.spacing, 8, AppTheme.spacing, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: '搜索备注关键词',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: (_searchController.text.isNotEmpty)
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              store.updateFilter(
                                (f) => f.copyWith(clearQuery: true),
                              );
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    store.updateFilter((f) => f.copyWith(query: value));
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: _openFilterSheet,
                icon: const Icon(Icons.tune),
                tooltip: '筛选',
                style: IconButton.styleFrom(
                  backgroundColor:
                      hasFilter ? AppTheme.primaryColor : null,
                  foregroundColor:
                      hasFilter ? Colors.white : null,
                ),
              ),
            ],
          ),
        ),
        if (hasFilter)
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppTheme.spacing),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _describeFilter(filter),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.primaryColor,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    store.clearFilter();
                    _searchController.clear();
                    setState(() {});
                  },
                  child: const Text('清除筛选'),
                ),
              ],
            ),
          ),
        Expanded(
          child: transactions.isEmpty
              ? EmptyState(
                  icon: Icons.search_off,
                  title: hasFilter ? '没有符合条件的交易' : '还没有交易记录',
                  message: hasFilter
                      ? '试着调整筛选条件或搜索关键词'
                      : '点击右下角按钮新增一笔交易',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      AppTheme.spacing, 8, AppTheme.spacing, 96),
                  itemCount: transactions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final t = transactions[index];
                    return Dismissible(
                      key: ValueKey('txn-${t.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: AppTheme.expenseColor,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      // Require explicit confirmation instead of dismissing.
                      confirmDismiss: (_) async {
                        await _confirmDelete(t);
                        return false;
                      },
                      child: TransactionTile(
                        transaction: t,
                        categoryName: store.categoryById(t.categoryId)?.name ??
                            '未知分类',
                        onTap: () => _openEditor(t),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _describeFilter(TransactionFilter f) {
    final parts = <String>[];
    if (f.type != null) parts.add('类型：${f.type!.label}');
    if (f.categoryIds != null && f.categoryIds!.isNotEmpty) {
      final names = f.categoryIds!
          .map((id) => _store.categoryById(id)?.name ?? '未知')
          .join('、');
      parts.add('分类：$names');
    }
    if (f.dateFrom != null || f.dateTo != null) {
      parts.add('日期：${_describeRange(f)}');
    }
    if (f.query != null && f.query!.trim().isNotEmpty) {
      parts.add('关键词：${f.query!.trim()}');
    }
    return parts.join(' · ');
  }

  String _describeRange(TransactionFilter f) {
    String fmt(DateTime? d) => d == null
        ? '…'
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '${fmt(f.dateFrom)} 至 ${fmt(f.dateTo)}';
  }
}

/// Filter editor: type, categories, date range.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.store});

  final FinanceStore store;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  TransactionType? _type;
  Set<int> _categoryIds = {};
  DateTimeRange? _range;

  @override
  void initState() {
    super.initState();
    final f = widget.store.filter;
    _type = f.type;
    _categoryIds = {...?f.categoryIds};
    _range = (f.dateFrom != null && f.dateTo != null)
        ? DateTimeRange(start: f.dateFrom!, end: f.dateTo!)
        : null;
  }

  List<Category> get _visibleCategories {
    final categories = widget.store.categories;
    if (_type == null) return categories;
    return categories.where((c) => c.type == _type).toList();
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _range,
    );
    if (picked != null) {
      setState(() => _range = picked);
    }
  }

  void _apply() {
    widget.store.setFilter(TransactionFilter(
      type: _type,
      categoryIds: _categoryIds.isEmpty ? null : _categoryIds,
      dateFrom: _range?.start,
      dateTo: _range?.end,
      query: widget.store.filter.query,
    ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final categories = _visibleCategories;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '筛选交易',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppTheme.spacing),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('全部'),
                  selected: _type == null,
                  onSelected: (_) => setState(() {
                    _type = null;
                    _categoryIds = {};
                  }),
                ),
                FilterChip(
                  label: const Text('收入'),
                  selected: _type == TransactionType.income,
                  onSelected: (_) => setState(() {
                    _type = TransactionType.income;
                    _categoryIds = {};
                  }),
                ),
                FilterChip(
                  label: const Text('支出'),
                  selected: _type == TransactionType.expense,
                  onSelected: (_) => setState(() {
                    _type = TransactionType.expense;
                    _categoryIds = {};
                  }),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing),
            Text('分类', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final c in categories)
                  FilterChip(
                    label: Text(c.name),
                    selected: _categoryIds.contains(c.id),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _categoryIds.add(c.id);
                      } else {
                        _categoryIds.remove(c.id);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppTheme.spacing),
            OutlinedButton.icon(
              onPressed: _pickRange,
              icon: const Icon(Icons.date_range),
              label: Text(
                _range == null
                    ? '选择日期范围'
                    : '${_fmt(_range!.start)} 至 ${_fmt(_range!.end)}',
              ),
            ),
            const SizedBox(height: AppTheme.spacing),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      widget.store.clearFilter();
                      Navigator.of(context).pop();
                    },
                    child: const Text('重置'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _apply,
                    child: const Text('应用'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
