import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../data/models/transaction.dart';
import '../../services/finance_service.dart';
import '../../state/category_store.dart';
import '../../state/transaction_store.dart';
import '../common/state_views.dart';
import 'transaction_form_page.dart';
import 'transaction_tile.dart';

/// Transaction list with filtering (type, category, date range) and
/// keyword search over notes.
class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final store = context.read<TransactionStore>();
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: store.filter.start != null && store.filter.end != null
          ? DateTimeRange(start: store.filter.start!, end: store.filter.end!)
          : null,
    );
    if (range != null) {
      // End is exclusive: include the picked last day fully.
      store.setFilter(
        TransactionFilter(
          type: store.filter.type,
          categoryId: store.filter.categoryId,
          keyword: _searchController.text,
          start: range.start,
          end: range.end.add(const Duration(days: 1)),
        ),
      );
    }
  }

  Future<bool> _confirmDelete(Transaction transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm-delete'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final txStore = context.watch<TransactionStore>();
    final categoryStore = context.watch<CategoryStore>();

    if (txStore.loading || categoryStore.loading) {
      return const LoadingView();
    }
    if (txStore.error != null) {
      return ErrorView(
        message: 'Failed to load transactions: ${txStore.error}',
        onRetry: txStore.load,
      );
    }

    final filter = txStore.filter;
    final categories = categoryStore.categories;
    final categoryById = {for (final c in categories) c.id: c};
    final visible = txStore.visibleTransactions;

    return Scaffold(
      appBar: AppBar(title: const Text('Transactions')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('transactions-add-button'),
        heroTag: 'transactions-fab',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TransactionFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.spacing,
                AppTheme.spacing,
                AppTheme.spacing,
                0,
              ),
              child: Column(
                children: [
                  TextField(
                    key: const Key('search-field'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search notes…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                txStore.setFilter(
                                  TransactionFilter(
                                    type: filter.type,
                                    categoryId: filter.categoryId,
                                    start: filter.start,
                                    end: filter.end,
                                  ),
                                );
                                setState(() {});
                              },
                            ),
                    ),
                    onChanged: (value) {
                      txStore.setFilter(
                        TransactionFilter(
                          type: filter.type,
                          categoryId: filter.categoryId,
                          start: filter.start,
                          end: filter.end,
                          keyword: value,
                        ),
                      );
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Wrap(
                    spacing: AppTheme.spacingSmall,
                    runSpacing: AppTheme.spacingSmall,
                    children: [
                      _TypeChip(
                        label: 'All',
                        selected: filter.type == null,
                        color: Theme.of(context).colorScheme.primary,
                        onSelected: () => txStore.setFilter(
                          TransactionFilter(
                            categoryId: filter.categoryId,
                            start: filter.start,
                            end: filter.end,
                            keyword: _searchController.text,
                          ),
                        ),
                      ),
                      _TypeChip(
                        label: 'Income',
                        selected: filter.type == TransactionType.income,
                        color: AppTheme.incomeColor,
                        onSelected: () => txStore.setFilter(
                          TransactionFilter(
                            type: TransactionType.income,
                            categoryId: filter.categoryId,
                            start: filter.start,
                            end: filter.end,
                            keyword: _searchController.text,
                          ),
                        ),
                      ),
                      _TypeChip(
                        label: 'Expense',
                        selected: filter.type == TransactionType.expense,
                        color: AppTheme.expenseColor,
                        onSelected: () => txStore.setFilter(
                          TransactionFilter(
                            type: TransactionType.expense,
                            categoryId: filter.categoryId,
                            start: filter.start,
                            end: filter.end,
                            keyword: _searchController.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int?>(
                          key: const Key('filter-category'),
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                          ),
                          initialValue: filter.categoryId,
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All categories'),
                            ),
                            for (final c in categories)
                              DropdownMenuItem<int?>(
                                value: c.id,
                                child: Text(
                                  '${c.type == TransactionType.income ? '↑' : '↓'} ${c.name}',
                                ),
                              ),
                          ],
                          onChanged: (value) => txStore.setFilter(
                            TransactionFilter(
                              type: filter.type,
                              categoryId: value,
                              start: filter.start,
                              end: filter.end,
                              keyword: _searchController.text,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingSmall),
                      OutlinedButton.icon(
                        key: const Key('filter-date-range'),
                        onPressed: _pickDateRange,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          filter.start == null
                              ? 'Dates'
                              : '${formatDate(filter.start!)}'
                                  '${filter.end == null ? '' : ' – '}${formatDate(filter.end!.subtract(const Duration(days: 1)))}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (!filter.isEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const Key('clear-filters'),
                        onPressed: () {
                          _searchController.clear();
                          txStore.clearFilter();
                          setState(() {});
                        },
                        icon: const Icon(Icons.filter_list_off),
                        label: const Text('Clear filters'),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: visible.isEmpty
                  ? EmptyState(
                      key: const Key('transactions-empty'),
                      icon: filter.isEmpty
                          ? Icons.receipt_long
                          : Icons.filter_list_off,
                      title: filter.isEmpty
                          ? 'No transactions yet'
                          : 'No matching transactions',
                      message: filter.isEmpty
                          ? 'Tap "Add" to record your first one.'
                          : 'Try adjusting the filters or search.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacing,
                        vertical: AppTheme.spacingSmall,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final t = visible[index];
                        return TransactionTile(
                          transaction: t,
                          category: categoryById[t.categoryId],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  TransactionFormPage(existing: t),
                            ),
                          ),
                          onDelete: () async {
                            final store = context.read<TransactionStore>();
                            final confirmed = await _confirmDelete(t);
                            if (confirmed) {
                              await store.remove(t.id!);
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    selectedColor: color.withValues(alpha: 0.15),
    onSelected: (_) => onSelected(),
  );
}