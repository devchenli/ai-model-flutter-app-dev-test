import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/category_repository.dart';
import '../../models/category.dart';
import '../../models/transaction_type.dart';
import '../../state/finance_store.dart';
import '../theme.dart';
import '../widgets/empty_state.dart';

/// Category management: list income/expense categories, add custom ones,
/// rename and delete (custom, unused only).
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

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
    final income = store.categoriesOf(TransactionType.income);
    final expense = store.categoriesOf(TransactionType.expense);
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spacing),
      children: [
        _CategoryGroup(
          title: '支出分类',
          color: AppTheme.expenseColor,
          categories: expense,
          type: TransactionType.expense,
        ),
        const SizedBox(height: AppTheme.spacing),
        _CategoryGroup(
          title: '收入分类',
          color: AppTheme.incomeColor,
          categories: income,
          type: TransactionType.income,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    required this.title,
    required this.color,
    required this.categories,
    required this.type,
  });

  final String title;
  final Color color;
  final List<Category> categories;
  final TransactionType type;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => _showEditor(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('新增'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (categories.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                '暂无分类，点击右上角「新增」添加',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ...categories.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CategoryTile(category: c),
              )),
      ],
    );
  }

  void _showEditor(BuildContext context, [Category? category]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CategoryFormSheet(type: type, category: category),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.forType(category.type);
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(Icons.label_outline, color: color, size: 20),
        ),
        title: Text(
          category.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: category.isDefault
            ? Text(
                '默认分类',
                style: Theme.of(context).textTheme.bodySmall,
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '重命名',
              icon: const Icon(Icons.edit_outlined, size: 20),
              onPressed: () => _rename(context),
            ),
            IconButton(
              tooltip: category.isDefault ? '默认分类不可删除' : '删除',
              icon: Icon(
                Icons.delete_outline,
                size: 20,
                color: category.isDefault
                    ? Theme.of(context).disabledColor
                    : null,
              ),
              onPressed: category.isDefault ? null : () => _delete(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final store = context.read<FinanceStore>();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(category: category),
    );
    if (name == null) return;
    try {
      await store.renameCategory(category, name);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _delete(BuildContext context) async {
    final store = context.read<FinanceStore>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('删除分类「${category.name}」'),
        content: const Text('确定要删除这个分类吗？删除后无法恢复。'),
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
    if (confirmed != true) return;
    final result = await store.deleteCategory(category.id);
    if (!context.mounted) return;
    final message = switch (result) {
      CategoryDeleteResult.deleted => '分类已删除',
      CategoryDeleteResult.isDefault => '默认分类不可删除',
      CategoryDeleteResult.notFound => '分类不存在',
      CategoryDeleteResult.inUse =>
        '该分类下仍有交易记录，无法删除。请先修改相关交易的分类。',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.category});

  final Category category;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.category.name);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '名称不能为空');
      return;
    }
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('重命名分类'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: '分类名称',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('保存'),
        ),
      ],
    );
  }
}

/// Sheet for creating a new category of [type] (or unused here for editing,
/// renaming is done through the dialog).
class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({required this.type, this.category});

  final TransactionType type;
  final Category? category;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _controller = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '名称不能为空');
      return;
    }
    setState(() => _saving = true);
    try {
      await context
          .read<FinanceStore>()
          .addCategory(name: name, type: widget.type);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.forType(widget.type);
    return Padding(
      padding: EdgeInsets.only(
        left: AppTheme.spacing,
        right: AppTheme.spacing,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppTheme.spacing,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '新增${widget.type.label}分类',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTheme.spacing),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: '分类名称',
              errorText: _error,
              prefixIcon: Icon(Icons.label_outline, color: color),
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppTheme.spacing),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '保存中…' : '保存'),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
