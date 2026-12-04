import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/finance_calculator.dart';
import '../../../core/utils/money.dart';

/// Income vs expense line chart.
class CashFlowLineChart extends StatelessWidget {
  const CashFlowLineChart({
    super.key,
    required this.points,
    this.height = 180,
    this.showLeftTitles = false,
  });

  final List<ChartPoint> points;
  final double height;
  final bool showLeftTitles;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color gridColor = theme.colorScheme.outline.withValues(alpha: 0.7);

    if (points.isEmpty) {
      return SizedBox(height: height);
    }

    final int peak = points.fold<int>(
      0,
      (int max, ChartPoint point) => math.max(max, point.peak),
    );
    final double maxY = peak == 0 ? 100000 : peak * 1.3;
    final double interval = maxY / 3;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: interval,
            getDrawingHorizontalLine: (double value) =>
                FlLine(color: gridColor, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: showLeftTitles,
                reservedSize: 46,
                interval: interval,
                getTitlesWidget: (double value, TitleMeta meta) => Text(
                  Money.compact(value.round()),
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int index = value.round();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  if (points.length > 8 && index.isOdd) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      points[index].label,
                      style: theme.textTheme.labelSmall,
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            _bar(
              points
                  .map((ChartPoint point) => point.income.toDouble())
                  .toList(),
              AppColors.emerald,
            ),
            _bar(
              points
                  .map((ChartPoint point) => point.expense.toDouble())
                  .toList(),
              AppColors.danger,
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (LineBarSpot spot) =>
                  theme.brightness == Brightness.dark
                  ? AppColors.darkSurfaceAlt
                  : AppColors.navy,
              getTooltipItems: (List<LineBarSpot> spots) => spots
                  .map(
                    (LineBarSpot spot) => LineTooltipItem(
                      Money.format(spot.y.round()),
                      TextStyle(
                        color: spot.bar.color ?? AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }

  LineChartBarData _bar(List<double> values, Color color) {
    return LineChartBarData(
      spots: <FlSpot>[
        for (int index = 0; index < values.length; index++)
          FlSpot(index.toDouble(), values[index]),
      ],
      isCurved: true,
      curveSmoothness: 0.25,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: 0.26),
            color.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}

/// Grouped bar chart comparing income and expense per month.
class MonthlyBarChart extends StatelessWidget {
  const MonthlyBarChart({super.key, required this.points, this.height = 200});

  final List<ChartPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color gridColor = theme.colorScheme.outline.withValues(alpha: 0.7);

    if (points.isEmpty) {
      return SizedBox(height: height);
    }

    final int peak = points.fold<int>(
      0,
      (int max, ChartPoint point) => math.max(max, point.peak),
    );
    final double maxY = peak == 0 ? 100000 : peak * 1.25;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (BarChartGroupData group) =>
                  theme.brightness == Brightness.dark
                  ? AppColors.darkSurfaceAlt
                  : AppColors.navy,
              getTooltipItem:
                  (
                    BarChartGroupData group,
                    int groupIndex,
                    BarChartRodData rod,
                    int rodIndex,
                  ) {
                    final String kind = rodIndex == 0 ? 'Masuk' : 'Keluar';
                    return BarTooltipItem(
                      '${points[group.x].label} • $kind\n'
                      '${Money.format(rod.toY.round())}',
                      const TextStyle(
                        color: AppColors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 3,
            getDrawingHorizontalLine: (double value) =>
                FlLine(color: gridColor, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (double value, TitleMeta meta) {
                  final int index = value.round();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 8,
                    child: Text(
                      points[index].label,
                      style: theme.textTheme.labelSmall,
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: <BarChartGroupData>[
            for (int index = 0; index < points.length; index++)
              BarChartGroupData(
                x: index,
                barsSpace: 5,
                barRods: <BarChartRodData>[
                  BarChartRodData(
                    toY: points[index].income.toDouble(),
                    color: AppColors.emerald,
                    width: 9,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  BarChartRodData(
                    toY: points[index].expense.toDouble(),
                    color: AppColors.danger,
                    width: 9,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// One slice of the category donut.
class CategorySlice {
  const CategorySlice({
    required this.name,
    required this.color,
    required this.amount,
  });

  final String name;
  final Color color;
  final int amount;
}

/// Donut chart of expenses per category.
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.slices,
    this.size = 168,
    this.centerLabel = 'Total',
  });

  final List<CategorySlice> slices;
  final double size;
  final String centerLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final int total = slices.fold(
      0,
      (int sum, CategorySlice slice) => sum + slice.amount,
    );

    if (slices.isEmpty || total == 0) {
      return SizedBox(
        height: size,
        child: Center(
          child: Text(
            'Belum ada pengeluaran',
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    return SizedBox(
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: size * 0.34,
              startDegreeOffset: -90,
              sections: slices
                  .map(
                    (CategorySlice slice) => PieChartSectionData(
                      value: slice.amount.toDouble(),
                      color: slice.color,
                      radius: size * 0.16,
                      showTitle: false,
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(centerLabel, style: theme.textTheme.labelSmall),
              const SizedBox(height: 2),
              Text(
                Money.compact(total),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
