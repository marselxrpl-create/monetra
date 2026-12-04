
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/animated_amount.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/scale_tap.dart';
import '../../data/models/budget_model.dart';
import '../../data/models/savings_goal_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_type.dart';
import '../../services/storage_service.dart';
import '../../state/finance_provider.dart';
import '../../state/settings_provider.dart';
import '../settings/settings_screen.dart';
import '../statistics/widgets/charts.dart';
import '../transactions/transaction_detail_sheet.dart';
import '../transactions/transaction_form_sheet.dart';
import '../transactions/widgets/transaction_tile.dart';

/// Main overview screen.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onOpenTab,
    required this.onAddTransaction,
  });

  final void Function(int index) onOpenTab;
  final Future<void> Function() onAddTransaction;

  Future<void> _add(BuildContext context, TransactionType type) async {
    final bool? saved = await showTransactionFormSheet(
      context,
      initialType: type,
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            type == TransactionType.income
                ? 'Pemasukan tersimpan'
                : 'Pengeluaran tersimpan',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final SettingsProvider settings = context.watch<SettingsProvider>();
    final ThemeData theme = Theme.of(context);

    if (finance.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final List<TransactionModel> recent = finance.recentTransactions(5);
    final List<BudgetModel> budgets = finance.budgets;
    final List<SavingsGoalModel> goals = finance.goals;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: finance.refreshAll,
          edgeOffset: 8,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 130),
            children: <Widget>[
              _Header(settings: settings),
              const SizedBox(height: 18),
              _BalanceCard(settings: settings, finance: finance),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _QuickAction(
                      label: 'Pemasukan',
                      icon: Icons.south_west_rounded,
                      color: AppColors.emerald,
                      onTap: () => _add(context, TransactionType.income),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickAction(
                      label: 'Pengeluaran',
                      icon: Icons.north_east_rounded,
                      color: AppColors.danger,
                      onTap: () => _add(context, TransactionType.expense),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              AppCard(
                child: Column(
                  children: <Widget>[
                    const SectionHeader(
                      title: 'Arus kas 7 hari',
                      subtitle: 'Pemasukan dan pengeluaran harian',
                    ),
                    const SizedBox(height: 16),
                    CashFlowLineChart(
                      points: finance.weeklySeries,
                      height: 160,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        _LegendDot(
                          color: AppColors.emerald,
                          label:
                              'Masuk ${Money.compact(finance.weeklySeries.fold(0, (int s, p) => s + p.income))}',
                        ),
                        const SizedBox(width: 16),
                        _LegendDot(
                          color: AppColors.danger,
                          label:
                              'Keluar ${Money.compact(finance.weeklySeries.fold(0, (int s, p) => s + p.expense))}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _BudgetSummary(
                budgets: budgets,
                totalLimit: finance.totalBudgetLimit,
                totalSpent: finance.totalBudgetSpent,
                onTap: () => onOpenTab(3),
              ),
              const SizedBox(height: 14),
              _SavingsSummary(
                goals: goals,
                totalSaved: finance.totalSaved,
                onTap: () => onOpenTab(4),
              ),
              const SizedBox(height: 22),
              SectionHeader(
                title: 'Transaksi terakhir',
                subtitle: '5 catatan terbaru',
                actionLabel: 'Lihat semua',
                onAction: () => onOpenTab(1),
              ),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: recent.isEmpty
                    ? EmptyState(
                        compact: true,
                        icon: Icons.receipt_long_rounded,
                        title: 'Belum ada transaksi',
                        message:
                            'Mulai catat pemasukan atau pengeluaran pertamamu.',
                        actionLabel: 'Tambah transaksi',
                        onAction: onAddTransaction,
                      )
                    : Column(
                        children: <Widget>[
                          for (int index = 0; index < recent.length; index++)
                            Column(
                              children: <Widget>[
                                TransactionTile(
                                  transaction: recent[index],
                                  onTap: () => showTransactionDetailSheet(
                                    context,
                                    recent[index],
                                  ),
                                ),
                                if (index != recent.length - 1)
                                  Divider(
                                    color: theme.colorScheme.outline.withValues(
                                      alpha: 0.6,
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'Semua data tersimpan lokal di perangkat ini',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.settings});

  final SettingsProvider settings;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? photoPath = settings.photoPath;

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Halo, ${settings.displayName}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                AppDate.long(DateTime.now()),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
        ScaleTap(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<Widget>(builder: (_) => const SettingsScreen()),
            );
          },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.emeraldGradient,
              image: photoPath != null
                  ? DecorationImage(
                      image: StorageService.imageFrom(photoPath),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            alignment: Alignment.center,
            child: photoPath == null
                ? const Icon(
                    Icons.settings_rounded,
                    color: AppColors.darkNavy,
                    size: 22,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.settings, required this.finance});

  final SettingsProvider settings;
  final FinanceProvider finance;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool hidden = settings.hideBalance;

    return AppCard(
      gradient: AppColors.balanceGradient,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.account_balance_wallet_rounded,
                size: 16,
                color: AppColors.lightEmerald.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 8),
              Text(
                'Total saldo',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => settings.setHideBalance(!hidden),
                icon: Icon(
                  hidden
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 18,
                  color: AppColors.white.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedAmount(
            value: finance.balance,
            hidden: hidden,
            style: theme.textTheme.displaySmall?.copyWith(
              color: AppColors.white,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _AmountColumn(
                    label: 'Pemasukan',
                    amount: finance.totals.income,
                    color: AppColors.lightEmerald,
                    icon: Icons.arrow_downward_rounded,
                    hidden: hidden,
                  ),
                ),
                Container(
                  width: 1,
                  height: 34,
                  color: AppColors.white.withValues(alpha: 0.12),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 14),
                    child: _AmountColumn(
                      label: 'Pengeluaran',
                      amount: finance.totals.expense,
                      color: const Color(0xFFFCA5A5),
                      icon: Icons.arrow_upward_rounded,
                      hidden: hidden,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountColumn extends StatelessWidget {
  const _AmountColumn({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    required this.hidden,
  });

  final String label;
  final int amount;
  final Color color;
  final IconData icon;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.white.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        AnimatedAmount(
          value: amount,
          hidden: hidden,
          duration: const Duration(milliseconds: 500),
          style: theme.textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return ScaleTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.28)),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _BudgetSummary extends StatelessWidget {
  const _BudgetSummary({
    required this.budgets,
    required this.totalLimit,
    required this.totalSpent,
    required this.onTap,
  });

  final List<BudgetModel> budgets;
  final int totalLimit;
  final int totalSpent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (budgets.isEmpty) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.pie_chart_outline_rounded,
                color: AppColors.warning,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Atur anggaran bulan ini',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Batasi pengeluaran per kategori agar lebih terkendali.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
    }

    final double progress = totalLimit == 0
        ? 0
        : (totalSpent / totalLimit).clamp(0.0, 1.0);
    final Color barColor = totalSpent > totalLimit
        ? AppColors.danger
        : (progress >= 0.8 ? AppColors.warning : AppColors.emerald);

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: 'Anggaran bulan ini',
            subtitle: '${budgets.length} kategori',
            actionLabel: 'Kelola',
            onAction: onTap,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                Money.format(totalSpent),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'dari ${Money.format(totalLimit)}',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: barColor.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(
                totalSpent > totalLimit
                    ? 'Melebihi anggaran ${Money.format(totalSpent - totalLimit)}'
                    : 'Sisa ${Money.format(totalLimit - totalSpent)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: barColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: barColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavingsSummary extends StatelessWidget {
  const _SavingsSummary({
    required this.goals,
    required this.totalSaved,
    required this.onTap,
  });

  final List<SavingsGoalModel> goals;
  final int totalSaved;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    if (goals.isEmpty) {
      return AppCard(
        onTap: onTap,
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.flag_rounded,
                color: AppColors.emerald,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Buat target tabungan',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Laptop, HP, atau dana darurat. Pantau progresnya.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      );
    }

    final SavingsGoalModel goal = goals.first;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            title: 'Target tabungan',
            subtitle: goals.length == 1
                ? '1 target aktif'
                : '${goals.length} target aktif',
            actionLabel: 'Lihat',
            onAction: onTap,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.savings_rounded,
                  color: AppColors.emerald,
                  size: 20,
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
                      '${Money.format(goal.saved)} dari '
                      '${Money.format(goal.targetAmount)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${(goal.progress * 100).round()}%',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.emerald,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 8,
              backgroundColor: AppColors.emerald.withValues(alpha: 0.16),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Total terkumpul ${Money.format(totalSaved)}',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
