import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/period_selector.dart';
import '../../core/widgets/stat_card.dart';
import '../../data/models/budget_model.dart';
import '../../state/finance_provider.dart';
import 'budget_form_sheet.dart';

/// Monthly budgets per expense category.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _openForm(BuildContext context, {BudgetModel? existing}) async {
    final bool? saved = await showBudgetFormSheet(context, existing: existing);
    if (saved == true && context.mounted) {
      AppSnackBar.success(context, 'Anggaran tersimpan');
    }
  }

  Future<void> _delete(BuildContext context, BudgetModel budget) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Hapus anggaran?',
      message:
          'Anggaran ${budget.categoryName ?? ''} sebesar '
          '${Money.format(budget.amountLimit)} akan dihapus.',
    );
    if (!confirmed || !context.mounted) return;
    final FinanceProvider finance = context.read<FinanceProvider>();
    await finance.deleteBudget(budget.id);
    if (!context.mounted) return;
    AppSnackBar.info(context, 'Anggaran dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final ThemeData theme = Theme.of(context);
    final List<BudgetModel> budgets = finance.budgets;
    final int limit = finance.totalBudgetLimit;
    final int spent = finance.totalBudgetSpent;
    final double ratio = limit == 0 ? 0 : spent / limit;
    final Color accent = budgetColor(ratio);

    return Scaffold(
      appBar: AppBar(title: const Text('Anggaran')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
        children: <Widget>[
          PeriodSelector(
            label: finance.periodLabel,
            onPrevious: () => finance.shiftPeriod(-1),
            onNext: () => finance.shiftPeriod(1),
          ),
          const SizedBox(height: 16),
          if (budgets.isEmpty)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.pie_chart_outline_rounded,
                title: 'Belum ada anggaran',
                message:
                    'Tetapkan batas pengeluaran per kategori untuk '
                    '${finance.periodLabel}.',
                actionLabel: 'Buat anggaran',
                onAction: () => _openForm(context),
              ),
            )
          else ...<Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SectionHeader(
                    title: 'Total anggaran',
                    subtitle:
                        '${budgets.length} kategori • ${finance.periodLabel}',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: StatCard(
                          label: 'Terpakai',
                          value: Money.format(spent),
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatCard(
                          label: 'Sisa',
                          value: Money.format((limit - spent).clamp(0, limit)),
                          color: limit - spent >= 0
                              ? AppColors.emerald
                              : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio.clamp(0.0, 1.0),
                      minHeight: 9,
                      backgroundColor: accent.withValues(alpha: 0.16),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Dari total ${Money.format(limit)}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            if (finance.overBudgetCount > 0) ...<Widget>[
              const SizedBox(height: 12),
              _WarningBanner(
                message:
                    '${finance.overBudgetCount} anggaran sudah terlampaui. '
                    'Kurangi pengeluaran kategori tersebut.',
                color: AppColors.danger,
                icon: Icons.error_outline_rounded,
              ),
            ] else if (finance.budgetsNearLimit.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              _WarningBanner(
                message:
                    '${finance.budgetsNearLimit.length} anggaran mendekati '
                    'batas. Pantau pengeluaranmu.',
                color: AppColors.warning,
                icon: Icons.warning_amber_rounded,
              ),
            ],
          ],
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Anggaran per kategori',
            subtitle: finance.periodLabel,
          ),
          const SizedBox(height: 8),
          for (final BudgetModel budget in budgets)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BudgetCard(
                budget: budget,
                onEdit: () => _openForm(context, existing: budget),
                onDelete: () => _delete(context, budget),
              ),
            ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Tambah anggaran',
            icon: Icons.add_rounded,
            onPressed: () => _openForm(context),
          ),
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({
    required this.message,
    required this.color,
    required this.icon,
  });

  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.onEdit,
    required this.onDelete,
  });

  final BudgetModel budget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = budgetColor(budget.progress);
    final String status = budget.isOverBudget
        ? 'Terlampaui'
        : (budget.isNearLimit ? 'Mendekati batas' : 'Aman');

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CategoryAvatar(
                iconKey: budget.categoryIcon,
                color: budget.categoryColor == null
                    ? AppColors.emerald
                    : Color(budget.categoryColor!),
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      budget.categoryName ?? 'Kategori',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Money.format(budget.spent)} dari '
                      '${Money.format(budget.amountLimit)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusPill(label: status, color: color),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                onSelected: (String value) {
                  HapticFeedback.selectionClick();
                  if (value == 'edit') {
                    onEdit();
                  } else {
                    onDelete();
                  }
                },
                itemBuilder: (_) => const <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text('Edit anggaran'),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text('Hapus anggaran'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: budget.progress.clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: color.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Text(
                      budget.isOverBudget
                          ? 'Lebih ${Money.format(budget.spent - budget.amountLimit)}'
                          : 'Sisa ${Money.format(budget.remaining)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(budget.progress * 100).round()}%',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
