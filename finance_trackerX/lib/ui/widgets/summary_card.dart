import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../theme.dart';

/// Card showing a labelled amount. Used for balance/income/expense summaries.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.label,
    required this.cents,
    this.color,
    this.large = false,
  });

  final String label;
  final int cents;

  /// Amount color; defaults to [AppTheme.primaryColor].
  final Color? color;

  /// Larger text style for the hero (balance) card.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amountColor = color ?? theme.colorScheme.onSurface;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacing),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Money.format(cents),
                style: large
                    ? theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: amountColor,
                      )
                    : theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: amountColor,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
