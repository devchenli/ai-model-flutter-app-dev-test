import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/money.dart';
import '../data/models.dart';

/// 空状态占位组件。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.outline),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            if (action != null) ...[
              const SizedBox(height: AppTheme.spacingM),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// 错误状态占位组件（带重试）。
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                size: 56, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: AppTheme.spacingM),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: AppTheme.spacingM),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('重试'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 分类头像：圆形底色 + 名称首字。
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.colorFor(category.type == TransactionType.income);
    final label = category.name.isEmpty ? '?' : category.name.substring(0, 1);
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.12),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// 交易金额文本：收入绿色 +，支出红色 -。
class AmountText extends StatelessWidget {
  const AmountText({super.key, required this.cents, required this.isIncome});

  final int cents;
  final bool isIncome;

  @override
  Widget build(BuildContext context) {
    return Text(
      Money.formatSigned(cents, positive: isIncome),
      style: TextStyle(
        color: AppTheme.colorFor(isIncome),
        fontWeight: FontWeight.w700,
        fontSize: 16,
      ),
    );
  }
}
