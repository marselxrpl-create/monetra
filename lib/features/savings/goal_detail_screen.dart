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
import '../../core/widgets/stat_card.dart';
import '../../data/models/savings_contribution_model.dart';
import '../../data/models/savings_goal_model.dart';
import '../../state/finance_provider.dart';
import 'goal_form_sheet.dart';

/// Detail screen for one savings goal including contribution history.
class GoalDetailScreen extends StatefulWidget {
  const GoalDetailScreen({super.key, required this.goalId});

  final int goalId;

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  late Future<List<SavingsContributionModel>> _contributions;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _contributions = context.read<FinanceProvider>().contributionsFor(
      widget.goalId,
    );
  }

  Future<void> _addContribution(SavingsGoalModel goal) async {
    final bool? saved = await showContributionSheet(
      context,
      goalId: goal.id,
      goalName: goal.name,
    );
    if (saved != true || !mounted) return;
    setState(_load);
    AppSnackBar.success(context, 'Kontribusi tersimpan');
  }

  Future<void> _deleteContribution(
    SavingsContributionModel contribution,
  ) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Hapus kontribusi?',
      message: '${Money.format(contribution.amount)} akan dihapus dari target.',
    );
    if (!confirmed || !mounted) return;
    await context.read<FinanceProvider>().deleteContribution(contribution.id);
    if (!mounted) return;
    setState(_load);
    AppSnackBar.info(context, 'Kontribusi dihapus');
  }

  Future<void> _editGoal(SavingsGoalModel goal) async {
    final bool? saved = await showGoalFormSheet(context, existing: goal);
    if (saved == true && mounted) {
      AppSnackBar.success(context, 'Target diperbarui');
    }
  }

  Future<void> _deleteGoal(SavingsGoalModel goal) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Hapus target?',
      message:
          'Target "${goal.name}" beserta seluruh kontribusinya akan '
          'dihapus permanen.',
    );
    if (!confirmed || !mounted) return;
    final NavigatorState navigator = Navigator.of(context);
    await context.read<FinanceProvider>().deleteGoal(goal.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final ThemeData theme = Theme.of(context);
    final SavingsGoalModel? goal = finance.goalById(widget.goalId);

    if (goal == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Target tabungan')),
        body: const EmptyState(
          icon: Icons.flag_rounded,
          title: 'Target tidak ditemukan',
          message: 'Target ini mungkin sudah dihapus.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(goal.name),
        actions: <Widget>[
          PopupMenuButton<String>(
            onSelected: (String value) {
              if (value == 'edit') _editGoal(goal);
              if (value == 'archive') _archive(goal);
              if (value == 'delete') _deleteGoal(goal);
            },
            itemBuilder: (_) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'edit',
                child: Text('Edit target'),
              ),
              PopupMenuItem<String>(
                value: 'archive',
                child: Text(goal.isArchived ? 'Aktifkan lagi' : 'Arsipkan'),
              ),
              const PopupMenuItem<String>(
                value: 'delete',
                child: Text('Hapus target'),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: <Widget>[
          AppCard(
            gradient: AppColors.balanceGradient,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Progres target',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: AppColors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                    Text(
                      '${(goal.progress * 100).round()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: AppColors.lightEmerald,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  Money.format(goal.saved),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'dari ${Money.format(goal.targetAmount)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.white.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: goal.progress,
                    minHeight: 9,
                    backgroundColor: AppColors.white.withValues(alpha: 0.14),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: StatCard(
                  label: 'Terkumpul',
                  value: Money.compact(goal.saved),
                  color: AppColors.emerald,
                  icon: Icons.savings_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Sisa',
                  value: Money.compact(goal.remaining),
                  color: AppColors.warning,
                  icon: Icons.timelapse_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Target',
                  value: Money.compact(goal.targetAmount),
                  color: AppColors.secondaryNavy,
                  icon: Icons.flag_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: <Widget>[
                _InfoRow(
                  icon: Icons.event_rounded,
                  label: 'Target tanggal',
                  value: goal.targetDate == null
                      ? 'Tidak ditentukan'
                      : AppDate.long(goal.targetDate!),
                ),
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Sisa waktu',
                  value: goal.daysLeft == null
                      ? '-'
                      : (goal.daysLeft! >= 0
                            ? '${goal.daysLeft} hari'
                            : 'Lewat ${-goal.daysLeft!} hari'),
                ),
                const SizedBox(height: 10),
                _InfoRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Dibuat',
                  value: AppDate.short(goal.createdAt),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'Tambah tabungan',
            icon: Icons.add_rounded,
            onPressed: () => _addContribution(goal),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Riwayat kontribusi',
            subtitle: 'Tersimpan di perangkat ini',
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<SavingsContributionModel>>(
            future: _contributions,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<List<SavingsContributionModel>> snapshot,
                ) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final List<SavingsContributionModel> items =
                      snapshot.data ?? <SavingsContributionModel>[];
                  if (items.isEmpty) {
                    return const EmptyState(
                      compact: true,
                      icon: Icons.savings_outlined,
                      title: 'Belum ada kontribusi',
                      message: 'Tambahkan tabungan pertama untuk target ini.',
                    );
                  }
                  return AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Column(
                      children: items
                          .map((SavingsContributionModel item) {
                            return Column(
                              children: <Widget>[
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppColors.emerald.withValues(
                                        alpha: 0.13,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.savings_rounded,
                                      size: 18,
                                      color: AppColors.emerald,
                                    ),
                                  ),
                                  title: Text(
                                    Money.format(item.amount),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    item.note?.isNotEmpty == true
                                        ? '${AppDate.short(item.contributionDate)} • ${item.note}'
                                        : AppDate.short(item.contributionDate),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  trailing: IconButton(
                                    onPressed: () => _deleteContribution(item),
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          })
                          .toList(growable: false),
                    ),
                  );
                },
          ),
        ],
      ),
    );
  }

  Future<void> _archive(SavingsGoalModel goal) async {
    final FinanceProvider finance = context.read<FinanceProvider>();
    final NavigatorState navigator = Navigator.of(context);
    await finance.setGoalArchived(goal.id, !goal.isArchived);
    if (!mounted) return;
    navigator.pop();
    AppSnackBar.info(
      context,
      goal.isArchived ? 'Target diaktifkan lagi' : 'Target diarsipkan',
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
