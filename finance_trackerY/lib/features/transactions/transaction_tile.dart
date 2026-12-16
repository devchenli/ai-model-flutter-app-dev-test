import 'package:material_ui/material_ui.dart';

import '../../core/app_theme.dart';
import '../../core/formatters.dart';
import '../../core/money.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';

/// One row in the transaction list.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    this.onTap,
    this.onDelete,
  });

  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  Color _color(BuildContext context) => transaction.type == TransactionType.income
      ? AppTheme.incomeColor
      : AppTheme.expenseColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.type == TransactionType.income;
    final prefix = isIncome ? '+' : '-';
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: _color(context).withValues(alpha: 0.12),
        child: Icon(
          isIncome ? Icons.arrow_upward : Icons.arrow_downward,
          color: _color(context),
          size: 20,
        ),
      ),
      title: Text(category?.name ?? 'Unknown category'),
      subtitle: Text(
        transaction.note != null && transaction.note!.isNotEmpty
            ? '${formatDate(transaction.date)} · ${transaction.note}'
            : formatDate(transaction.date),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$prefix${MoneyCents.format(transaction.amountCents)}',
            style: theme.textTheme.titleMedium
                ?.copyWith(color: _color(context), fontWeight: FontWeight.w600),
          ),
          if (onDelete != null)
            IconButton(
              key: Key('delete-${transaction.id}'),
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete transaction',
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}