import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/category_avatar.dart';
import '../../../core/widgets/scale_tap.dart';
import '../../../data/models/transaction_model.dart';

/// One row in the transaction history / recent list.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.showDate = false,
  });

  final TransactionModel transaction;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color amountColor = transaction.isIncome
        ? AppColors.emerald
        : AppColors.danger;
    final String subtitle = _subtitle();

    return ScaleTap(
      onTap: onTap,
      scale: 0.99,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: <Widget>[
            CategoryAvatar(
              iconKey: transaction.categoryIcon,
              color: transaction.categoryColor == null
                  ? theme.colorScheme.primary
                  : Color(transaction.categoryColor!),
              size: 44,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    transaction.categoryName ?? 'Tanpa kategori',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  '${transaction.isIncome ? '+' : '-'}${Money.format(transaction.amount)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: amountColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppDate.format(transaction.transactionDate),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _subtitle() {
    final String note = transaction.note?.trim() ?? '';
    if (note.isNotEmpty) return note;
    if (showDate) return AppDate.short(transaction.transactionDate);
    return transaction.type.label;
  }
}
