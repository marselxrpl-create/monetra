import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/app_date.dart';
import '../../core/utils/finance_calculator.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/period_selector.dart';
import '../../core/widgets/stat_card.dart';
import '../../data/models/category_model.dart';
import '../../state/finance_provider.dart';
import 'widgets/charts.dart';

/// Charts and insights built from the transactions stored in SQLite.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  Future<void> _pickPeriod(
    BuildContext context,
    FinanceProvider finance,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: finance.period,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
      helpText: 'Pilih bulan statistik',
    );
    if (picked == null) return;
    await finance.setPeriod(picked);
  }

  @override
  Widget build(BuildContext context) {
    final FinanceProvider finance = context.watch<FinanceProvider>();
    final ThemeData theme = Theme.of(context);
    final FinanceTotals totals = finance.periodTotals;
    final List<ChartPoint> monthly = finance.monthlySeries;
    final Map<int, int> byCategory = finance.expenseByCategoryForPeriod;

    final List<MapEntry<int, int>> ordered = byCategory.entries.toList()
      ..sort(
        (MapEntry<int, int> a, MapEntry<int, int> b) =>
            b.value.compareTo(a.value),
      );

    final List<CategorySlice> slices = <CategorySlice>[];
    int others = 0;
    for (int index = 0; index < ordered.length; index++) {
      final MapEntry<int, int> entry = ordered[index];
      final CategoryModel? category = finance.categoryById(entry.key);
      if (index < 5) {
        slices.add(
          CategorySlice(
            name: category?.name ?? 'Lainnya',
            color: category?.color ?? AppColors.textSecondary,
            amount: entry.value,
          ),
        );
      } else {
        others += entry.value;
      }
    }
    if (others > 0) {
      slices.add(
        CategorySlice(
          name: 'Kategori lain',
          color: AppColors.textSecondary,
          amount: others,
        ),
      );
    }

    final int daysInMonth = AppDate.daysInMonth(
      finance.period.year,
      finance.period.month,
    );
    final int averagePerDay = daysInMonth == 0
        ? 0
        : (totals.expense / daysInMonth).round();
    final int monthTransactionCount = finance.transactions
        .where(
          (dynamic item) =>
              item.transactionDate.year == finance.period.year &&
              item.transactionDate.month == finance.period.month,
        )
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
        children: <Widget>[
          PeriodSelector(
            label: finance.periodLabel,
            onPrevious: () => finance.shiftPeriod(-1),
            onNext: () => finance.shiftPeriod(1),
            onLabelTap: () => _pickPeriod(context, finance),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: StatCard(
                  label: 'Pemasukan',
                  value: Money.compact(totals.income),
                  color: AppColors.emerald,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Pengeluaran',
                  value: Money.compact(totals.expense),
                  color: AppColors.danger,
                  icon: Icons.north_east_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: 'Selisih',
                  value: Money.compact(totals.balance),
                  color: totals.balance >= 0
                      ? AppColors.emerald
                      : AppColors.danger,
                  icon: Icons.balance_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SectionHeader(
                  title: 'Perbandingan 6 bulan',
                  subtitle: 'Pemasukan vs pengeluaran',
                ),
                const SizedBox(height: 16),
                MonthlyBarChart(points: monthly),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    _Dot(color: AppColors.emerald, label: 'Pemasukan'),
                    const SizedBox(width: 16),
                    _Dot(color: AppColors.danger, label: 'Pengeluaran'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SectionHeader(
                  title: 'Pengeluaran per kategori',
                  subtitle: finance.periodLabel,
                ),
                const SizedBox(height: 16),
                if (slices.isEmpty)
                  const EmptyState(
                    compact: true,
                    icon: Icons.pie_chart_outline_rounded,
                    title: 'Belum ada pengeluaran',
                    message: 'Catat pengeluaran untuk melihat rinciannya.',
                  )
                else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: CategoryDonutChart(slices: slices, size: 160),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: slices
                              .map(
                                (CategorySlice slice) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: slice.color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          slice.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ),
                                      Text(
                                        Money.compact(slice.amount),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SectionHeader(
                  title: 'Ringkasan keuangan',
                  subtitle: 'Berdasarkan data tersimpan',
                ),
                const SizedBox(height: 14),
                _InsightRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Rata-rata pengeluaran per hari',
                  value: Money.format(averagePerDay),
                ),
                _InsightRow(
                  icon: Icons.receipt_long_rounded,
                  label: 'Jumlah transaksi bulan ini',
                  value: '$monthTransactionCount transaksi',
                ),
                _InsightRow(
                  icon: Icons.trending_up_rounded,
                  label: 'Rasio pengeluaran terhadap pemasukan',
                  value: totals.income == 0
                      ? 'Belum ada pemasukan'
                      : '${((totals.expense / totals.income) * 100).round()}%',
                ),
                _InsightRow(
                  icon: Icons.savings_rounded,
                  label: 'Total dana di target tabungan',
                  value: Money.format(finance.totalSaved),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.label});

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

class _InsightRow extends StatelessWidget {
  const _InsightRow({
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
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 17, color: AppColors.emerald),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: theme.textTheme.bodySmall)),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
