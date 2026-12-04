import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/scale_tap.dart';
import '../../core/widgets/stat_card.dart';
import '../../data/models/savings_goal_model.dart';
import '../../state/finance_provider.dart';
import 'goal_detail_screen.dart';
import 'goal_form_sheet.dart';

/// List of savings goals with progress.
class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  Future<void> _create(BuildContext context) async {
    final bool? saved = await showGoalFormSheet(context);
    if (saved == true && context.mounted) {
      AppSnackBar.success(context, 'Target tabungan dibuat');
    }
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final ThemeData theme = Theme.of(context);
    final List<SavingsGoalModel> goals = finance.goals;
    final List<SavingsGoalModel> archived = finance.archivedGoals;

    return Scaffold(
      appBar: AppBar(title: const Text('Target tabungan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
        children: <Widget>[
          AppCard(
            gradient: AppColors.balanceGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Total terkumpul',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  Money.format(finance.totalSaved),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  goals.isEmpty
                      ? 'Belum ada target aktif'
                      : '${goals.length} target aktif',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.lightEmerald,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(
            title: 'Target aktif',
            subtitle: 'Ketuk kartu untuk melihat rincian',
          ),
          const SizedBox(height: 10),
          if (goals.isEmpty)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.flag_rounded,
                title: 'Belum ada target',
                message: 'Buat target seperti laptop, HP, atau dana darurat.',
                actionLabel: 'Buat target',
                onAction: () => _create(context),
              ),
            )
          else
            for (final SavingsGoalModel goal in goals)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GoalCard(goal: goal),
              ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'Buat target baru',
            icon: Icons.add_rounded,
            onPressed: () => _create(context),
          ),
          if (archived.isNotEmpty) ...<Widget>[
            const SizedBox(height: 22),
            SectionHeader(
              title: 'Diarsipkan',
              subtitle: '${archived.length} target',
            ),
            const SizedBox(height: 8),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: archived
                    .map(
                      (SavingsGoalModel goal) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.archive_outlined,
                          color: AppColors.textSecondary,
                        ),
                        title: Text(
                          goal.name,
                          style: theme.textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          '${Money.format(goal.saved)} dari '
                          '${Money.format(goal.targetAmount)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: IconButton(
                          tooltip: 'Kembalikan',
                          onPressed: () async {
                            await context
                                .read<FinanceProvider>()
                                .setGoalArchived(goal.id, false);
                            if (!context.mounted) return;
                            AppSnackBar.info(context, 'Target dipulihkan');
                          },
                          icon: const Icon(Icons.unarchive_rounded),
                        ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final SavingsGoalModel goal;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int? daysLeft = goal.daysLeft;

    return ScaleTap(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<Widget>(
            builder: (_) => GoalDetailScreen(goalId: goal.id),
          ),
        );
      },
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    goal.isCompleted
                        ? Icons.verified_rounded
                        : Icons.savings_rounded,
                    color: AppColors.emerald,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        goal.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Money.format(goal.saved)} / '
                        '${Money.format(goal.targetAmount)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  label: '${(goal.progress * 100).round()}%',
                  color: goal.isCompleted
                      ? AppColors.emerald
                      : AppColors.secondaryNavy,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: goal.progress,
                minHeight: 8,
                backgroundColor: AppColors.emerald.withValues(alpha: 0.16),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Icon(
                  Icons.savings_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  goal.isCompleted
                      ? 'Target tercapai'
                      : 'Sisa ${Money.format(goal.remaining)}',
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                if (daysLeft != null)
                  Text(
                    daysLeft >= 0
                        ? '$daysLeft hari lagi'
                        : 'Lewat ${-daysLeft} hari',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: daysLeft < 0
                          ? AppColors.danger
                          : AppColors.textSecondary,
                    ),
                  )
                else
                  Text(
                    AppDate.short(goal.createdAt),
                    style: theme.textTheme.labelSmall,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Archive/delete actions shared with the detail screen.
Future<void> archiveGoal(BuildContext context, SavingsGoalModel goal) async {
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Arsipkan target?',
    message:
        'Target "${goal.name}" akan dipindah ke daftar arsip. '
        'Data kontribusi tetap tersimpan.',
    confirmLabel: 'Arsipkan',
    destructive: false,
  );
  if (!confirmed || !context.mounted) return;
  await context.read<FinanceProvider>().setGoalArchived(goal.id, true);
  if (!context.mounted) return;
  AppSnackBar.info(context, 'Target diarsipkan');
}
