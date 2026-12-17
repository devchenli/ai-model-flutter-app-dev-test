import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../data/models.dart';
import '../../state/finance_store.dart';
import '../../widgets/common.dart';

/// 分类管理页：默认分类 + 自定义分类的新增、改名、删除。
class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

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

    final incomeCategories = store.categoriesOfType(TransactionType.income);
    final expenseCategories = store.categoriesOfType(TransactionType.expense);

    return Scaffold(
      appBar: AppBar(title: const Text('分类')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCategoryDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('新增分类'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        children: [
          _CategorySection(
            title: '支出分类',
            categories: expenseCategories,
            usageCountOf: store.usageCountOf,
          ),
          const SizedBox(height: AppTheme.spacingL),
          _CategorySection(
            title: '收入分类',
            categories: incomeCategories,
            usageCountOf: store.usageCountOf,
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

/// 新增 / 编辑分类弹窗（顶层函数，供页面与各分区复用）。
Future<void> showCategoryDialog(BuildContext context,
    {Category? editing}) async {
  final store = context.read<FinanceStore>();
  final nameController = TextEditingController(text: editing?.name ?? '');
  TransactionType type = editing?.type ?? TransactionType.expense;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setStateDialog) => AlertDialog(
        title: Text(editing == null ? '新增分类' : '编辑分类'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: '分类名称',
                counterText: '',
              ),
            ),
            if (editing == null) ...[
              const SizedBox(height: AppTheme.spacingM),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                      value: TransactionType.expense, label: Text('支出')),
                  ButtonSegment(
                      value: TransactionType.income, label: Text('收入')),
                ],
                selected: {type},
                showSelectedIcon: false,
                onSelectionChanged: (selection) =>
                    setStateDialog(() => type = selection.first),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final navigator = Navigator.of(dialogContext);
              final messenger = ScaffoldMessenger.of(context);
              try {
                if (editing == null) {
                  await store.addCategory(name, type);
                } else {
                  await store.renameCategory(editing.id!, name);
                }
                navigator.pop();
                messenger.showSnackBar(SnackBar(
                  content: Text(editing == null ? '分类已创建' : '分类已改名'),
                ));
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('操作失败：$e')));
              }
            },
            child: const Text('保存'),
          ),
        ],
      ),
    ),
  );
}

/// 删除分类（含二次确认与关联交易迁移提示）。
Future<void> confirmDeleteCategory(
    BuildContext context, Category category) async {
  final store = context.read<FinanceStore>();
  final usage = store.usageCountOf(category.id!);
  final fallbackName = category.type == TransactionType.expense ? '其他' : '其他收入';

  final message = usage == 0
      ? '确定删除分类「${category.name}」吗？'
      : '分类「${category.name}」下有 $usage 笔交易。\n'
          '删除后这些交易将自动归入「$fallbackName」，不会丢失。';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('删除分类'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('取消'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('删除'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    final result = await store.deleteCategory(category.id!);
    messenger.showSnackBar(SnackBar(
      content: Text(result == CategoryDeleteResult.reassigned
          ? '分类已删除，相关交易已迁移到「$fallbackName」'
          : '分类已删除'),
    ));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('删除失败：$e')));
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.categories,
    required this.usageCountOf,
  });

  final String title;
  final List<Category> categories;
  final int Function(int) usageCountOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spacingXS, vertical: AppTheme.spacingS),
          child: Text(title, style: theme.textTheme.titleMedium),
        ),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < categories.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                _CategoryTile(
                  category: categories[i],
                  usageCount: usageCountOf(categories[i].id!),
                  onEdit: () =>
                      showCategoryDialog(context, editing: categories[i]),
                  onDelete: categories[i].isDefault
                      ? null
                      : () => confirmDeleteCategory(context, categories[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.usageCount,
    required this.onEdit,
    required this.onDelete,
  });

  final Category category;
  final int usageCount;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CategoryAvatar(category: category),
      title: Text(category.name),
      subtitle: Text(
        category.isDefault
            ? '默认分类'
            : usageCount > 0
                ? '自定义 · $usageCount 笔交易'
                : '自定义',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('edit_${category.id}'),
            icon: const Icon(Icons.edit_outlined, size: 20),
            tooltip: '改名',
            onPressed: onEdit,
          ),
          if (onDelete != null)
            IconButton(
              key: Key('delete_${category.id}'),
              icon: const Icon(Icons.delete_outline, size: 20),
              color: Theme.of(context).colorScheme.error,
              tooltip: '删除',
              onPressed: onDelete,
            )
          else
            const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
        ],
      ),
    );
  }
}
