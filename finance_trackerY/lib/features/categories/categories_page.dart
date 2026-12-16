import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../state/category_store.dart';
import '../common/state_views.dart';

/// Management of income/expense categories.
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<CategoryStore>();

    if (store.loading) {
      return const LoadingView();
    }
    if (store.error != null) {
      return ErrorView(
        message: 'Failed to load categories: ${store.error}',
        onRetry: store.load,
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('categories-add-button'),
        heroTag: 'categories-fab',
        onPressed: () => _showAddDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Category'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.spacing),
          children: [
            _CategorySection(
              title: 'Expense Categories',
              color: AppTheme.expenseColor,
              icon: Icons.arrow_downward,
              categories: store.categoriesOfType(TransactionType.expense),
            ),
            const SizedBox(height: AppTheme.spacing),
            _CategorySection(
              title: 'Income Categories',
              color: AppTheme.incomeColor,
              icon: Icons.arrow_upward,
              categories: store.categoriesOfType(TransactionType.income),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final store = context.read<CategoryStore>();
    final result = await showDialog<_NewCategory>(
      context: context,
      builder: (context) => const _CategoryDialog(),
    );
    if (result == null) return;
    try {
      await store.add(result.name, result.type);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add category: $e')),
        );
      }
    }
  }
}

class _NewCategory {
  const _NewCategory(this.name, this.type);

  final String name;
  final TransactionType type;
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.color,
    required this.icon,
    required this.categories,
  });

  final String title;
  final Color color;
  final IconData icon;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: AppTheme.spacingSmall),
        Card(
          child: Column(
            children: [
              for (final category in categories)
                ListTile(
                  key: Key('category-${category.id}'),
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  title: Text(category.name),
                  trailing: category.isDefault
                      ? const Icon(
                          Icons.lock_outline,
                          size: 18,
                          semanticLabel: 'Default category',
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: Key('edit-${category.id}'),
                              icon: const Icon(Icons.edit_outlined),
                              tooltip: 'Rename category',
                              onPressed: () =>
                                  _showRenameDialog(context, category),
                            ),
                            IconButton(
                              key: Key('delete-${category.id}'),
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Delete category',
                              onPressed: () =>
                                  _showDeleteDialog(context, category),
                            ),
                          ],
                        ),
                ),
            ],
          ),
        ),
        if (categories.isEmpty)
          const Padding(
            padding: EdgeInsets.all(AppTheme.spacingSmall),
            child: Text('No categories.'),
          ),
      ],
    );
  }

  Future<void> _showRenameDialog(BuildContext context, Category category) async {
    final controller = TextEditingController(text: category.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Category'),
        content: TextField(
          key: const Key('rename-field'),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('rename-confirm'),
            onPressed: () =>
                Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    if (!context.mounted) return;
    final store = context.read<CategoryStore>();
    try {
      await store.rename(category, name);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not rename: $e')),
        );
      }
    }
  }

  Future<void> _showDeleteDialog(BuildContext context, Category category) async {
    final store = context.read<CategoryStore>();
    final usage = await store.usageCount(category.id!);
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${category.name}"?'),
        content: Text(
          usage > 0
              ? 'This category is used by $usage transaction(s). '
                  'They will be moved to "Uncategorized". '
                  'This action cannot be undone.'
              : 'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('delete-category-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await store.delete(category);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete: $e')),
        );
      }
    }
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog();

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  final _controller = TextEditingController();
  TransactionType _type = TransactionType.expense;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name is required.');
      return;
    }
    Navigator.of(context).pop(_NewCategory(name, _type));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('New Category'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const Key('new-category-name'),
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: _error,
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: AppTheme.spacing),
        SegmentedButton<TransactionType>(
          segments: const [
            ButtonSegment(
              value: TransactionType.expense,
              label: Text('Expense'),
            ),
            ButtonSegment(value: TransactionType.income, label: Text('Income')),
          ],
          selected: {_type},
          onSelectionChanged: (s) => setState(() => _type = s.first),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('new-category-confirm'),
        onPressed: _submit,
        child: const Text('Add'),
      ),
    ],
  );
}