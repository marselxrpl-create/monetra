import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../data/models/transaction_model.dart';
import '../../state/finance_provider.dart';
import 'transaction_form_sheet.dart';

/// Shows transaction details with edit and delete actions.
Future<void> showTransactionDetailSheet(
  BuildContext context,
  TransactionModel transaction,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => TransactionDetailSheet(transactionId: transaction.id),
  );
}

class TransactionDetailSheet extends StatelessWidget {
  const TransactionDetailSheet({super.key, required this.transactionId});

  final int transactionId;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final TransactionModel? transaction = finance.transactionById(
      transactionId,
    );

    if (transaction == null) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Text('Transaksi tidak ditemukan.'),
      );
    }

    final Color accent = transaction.isIncome
        ? AppColors.emerald
        : AppColors.danger;
    final Color categoryColor = transaction.categoryColor == null
        ? accent
        : Color(transaction.categoryColor!);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Detail transaksi',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: Column(
              children: <Widget>[
                CategoryAvatar(
                  iconKey: transaction.categoryIcon,
                  color: categoryColor,
                  size: 64,
                ),
                const SizedBox(height: 12),
                Text(
                  transaction.categoryName ?? 'Tanpa kategori',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '${transaction.isIncome ? '+' : '-'}'
                  '${Money.format(transaction.amount)}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    transaction.type.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _DetailRow(
            icon: Icons.calendar_today_rounded,
            label: 'Tanggal',
            value: AppDate.long(transaction.transactionDate),
          ),
          _DetailRow(
            icon: Icons.edit_note_rounded,
            label: 'Catatan',
            value: transaction.note?.isNotEmpty == true
                ? transaction.note!
                : 'Tidak ada catatan',
          ),
          _DetailRow(
            icon: Icons.history_rounded,
            label: 'Dibuat',
            value:
                '${AppDate.short(transaction.createdAt)} • '
                '${AppDate.clock(transaction.createdAt)}',
          ),
          _DetailRow(
            icon: Icons.update_rounded,
            label: 'Terakhir diubah',
            value:
                '${AppDate.short(transaction.updatedAt)} • '
                '${AppDate.clock(transaction.updatedAt)}',
          ),
          const SizedBox(height: 22),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final NavigatorState navigator = Navigator.of(context);
                    final bool? saved = await showTransactionFormSheet(
                      context,
                      existing: transaction,
                    );
                    if (saved == true && navigator.mounted) {
                      navigator.pop();
                    }
                  },
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final bool confirmed = await showConfirmDialog(
                      context,
                      title: 'Hapus transaksi?',
                      message:
                          'Transaksi ${Money.format(transaction.amount)} akan '
                          'dihapus permanen dari database perangkat ini.',
                    );
                    if (!confirmed || !context.mounted) return;
                    final NavigatorState navigator = Navigator.of(context);
                    final ScaffoldMessengerState messenger =
                        ScaffoldMessenger.of(context);
                    await context.read<FinanceProvider>().deleteTransaction(
                      transaction.id,
                    );
                    navigator.pop();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Transaksi dihapus')),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          SizedBox(
            width: 108,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
