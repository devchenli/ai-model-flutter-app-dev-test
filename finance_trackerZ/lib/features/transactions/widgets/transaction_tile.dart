import 'package:material_ui/material_ui.dart';

import '../../../core/app_theme.dart';
import '../../../core/date_utils.dart';
import '../../../data/models.dart';
import '../../../widgets/common.dart';

/// 单条交易的列表项：分类头像 + 分类/备注 + 日期 + 金额。
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    this.showDivider = true,
    this.onTap,
    this.onDelete,
  });

  final TransactionEntry transaction;
  final Category? category;
  final bool showDivider;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.type == TransactionType.income;
    final categoryName = category?.name ?? '未分类';

    return Column(
      children: [
        if (showDivider) const Divider(height: 1),
        ListTile(
          onTap: onTap,
          leading: CategoryAvatar(
            category: category ??
                Category(id: -1, name: categoryName, type: transaction.type),
          ),
          title: Text(categoryName),
          subtitle: Text(
            transaction.note != null && transaction.note!.isNotEmpty
                ? '${transaction.note} · ${DateUtilsX.formatDate(transaction.date)}'
                : DateUtilsX.formatDate(transaction.date),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AmountText(cents: transaction.amountCents, isIncome: isIncome),
              if (onDelete != null)
                IconButton(
                  key: Key('delete_${transaction.id}'),
                  icon: const Icon(Icons.delete_outline, size: 22),
                  color: theme.colorScheme.outline,
                  tooltip: '删除',
                  onPressed: onDelete,
                ),
            ],
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
        ),
      ],
    );
  }
}
