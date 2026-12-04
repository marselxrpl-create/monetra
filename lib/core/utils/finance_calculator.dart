import '../utils/app_date.dart';
import '../utils/money.dart';
import '../../data/models/budget_model.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/transaction_type.dart';

/// Income and expense totals for a period.
class FinanceTotals {
  const FinanceTotals({this.income = 0, this.expense = 0});

  final int income;
  final int expense;

  int get balance => income - expense;
  int get volume => income + expense;
}

/// One point in a cash-flow chart.
class ChartPoint {
  const ChartPoint({
    required this.label,
    required this.year,
    required this.month,
    this.day = 0,
    this.income = 0,
    this.expense = 0,
  });

  final String label;
  final int year;
  final int month;
  final int day;
  final int income;
  final int expense;

  int get balance => income - expense;
  int get peak => income > expense ? income : expense;
  bool get isEmpty => income == 0 && expense == 0;
}

/// Pure aggregation logic shared by the dashboard, statistics, and tests.
class FinanceCalculator {
  const FinanceCalculator._();

  /// Totals for all transactions, or only those in [year] / [month].
  static FinanceTotals totals(
    Iterable<TransactionModel> source, {
    int? year,
    int? month,
  }) {
    int income = 0;
    int expense = 0;
    for (final TransactionModel item in source) {
      if (year != null && item.transactionDate.year != year) continue;
      if (month != null && item.transactionDate.month != month) continue;
      if (item.isIncome) {
        income += item.amount;
      } else {
        expense += item.amount;
      }
    }
    return FinanceTotals(income: income, expense: expense);
  }

  static int balance(Iterable<TransactionModel> source) =>
      totals(source).balance;

  /// Total expense per category id for the given period.
  static Map<int, int> expenseByCategory(
    Iterable<TransactionModel> source, {
    int? year,
    int? month,
  }) {
    final Map<int, int> result = <int, int>{};
    for (final TransactionModel item in source) {
      if (item.isIncome) continue;
      if (year != null && item.transactionDate.year != year) continue;
      if (month != null && item.transactionDate.month != month) continue;
      result[item.categoryId] = (result[item.categoryId] ?? 0) + item.amount;
    }
    return result;
  }

  /// Expense total for one category inside one month.
  static int spentForCategory(
    Iterable<TransactionModel> source,
    int categoryId,
    int year,
    int month,
  ) {
    int total = 0;
    for (final TransactionModel item in source) {
      if (item.isIncome || item.categoryId != categoryId) continue;
      if (item.transactionDate.year != year) continue;
      if (item.transactionDate.month != month) continue;
      total += item.amount;
    }
    return total;
  }

  /// Returns copies of [budgets] with their `spent` value filled in.
  static List<BudgetModel> applySpending(
    List<BudgetModel> budgets,
    Iterable<TransactionModel> source,
  ) {
    return budgets
        .map(
          (BudgetModel budget) => budget.copyWith(
            spent: spentForCategory(
              source,
              budget.categoryId,
              budget.periodYear,
              budget.periodMonth,
            ),
          ),
        )
        .toList(growable: false);
  }

  /// Cash flow for the last [days] days, ending at [anchor].
  static List<ChartPoint> dailyCashFlow(
    Iterable<TransactionModel> source, {
    int days = 7,
    DateTime? anchor,
  }) {
    final DateTime end = AppDate.dateOnly(anchor ?? DateTime.now());
    final DateTime start = end.subtract(Duration(days: days - 1));
    final List<ChartPoint> points = <ChartPoint>[];
    for (int index = 0; index < days; index++) {
      final DateTime day = DateTime(start.year, start.month, start.day + index);
      int income = 0;
      int expense = 0;
      for (final TransactionModel item in source) {
        if (!AppDate.isSameDay(item.transactionDate, day)) continue;
        if (item.isIncome) {
          income += item.amount;
        } else {
          expense += item.amount;
        }
      }
      points.add(
        ChartPoint(
          label: '${day.day}',
          year: day.year,
          month: day.month,
          day: day.day,
          income: income,
          expense: expense,
        ),
      );
    }
    return points;
  }

  /// Cash flow for the last [months] months, ending at [anchor]'s month.
  static List<ChartPoint> monthlyCashFlow(
    Iterable<TransactionModel> source, {
    int months = 6,
    DateTime? anchor,
  }) {
    final DateTime base = anchor ?? DateTime.now();
    final List<ChartPoint> points = <ChartPoint>[];
    for (int index = months - 1; index >= 0; index--) {
      final DateTime month = AppDate.addMonths(
        DateTime(base.year, base.month, 1),
        -index,
      );
      final FinanceTotals totals = FinanceCalculator.totals(
        source,
        year: month.year,
        month: month.month,
      );
      points.add(
        ChartPoint(
          label: AppDate.monthShort(month.month),
          year: month.year,
          month: month.month,
          income: totals.income,
          expense: totals.expense,
        ),
      );
    }
    return points;
  }

  /// Search / filter used by the transaction history screen.
  static List<TransactionModel> filter(
    List<TransactionModel> source, {
    String query = '',
    TransactionType? type,
    int? categoryId,
    String? categoryName,
    DateTime? from,
    DateTime? to,
  }) {
    final String needle = query.trim().toLowerCase();
    final DateTime? start = from == null ? null : AppDate.dateOnly(from);
    final DateTime? end = to == null ? null : AppDate.dateOnly(to);
    return source
        .where((TransactionModel item) {
          if (type != null && item.type != type) return false;
          if (categoryId != null && item.categoryId != categoryId) return false;
          if (categoryName != null) {
            if ((item.categoryName ?? '').toLowerCase() !=
                categoryName.toLowerCase())
              return false;
          }
          final DateTime date = AppDate.dateOnly(item.transactionDate);
          if (start != null && date.isBefore(start)) return false;
          if (end != null && date.isAfter(end)) return false;
          if (needle.isNotEmpty) {
            final String haystack =
                '${item.note ?? ''} ${item.categoryName ?? ''} '
                        '${Money.group(item.amount)} ${item.amount}'
                    .toLowerCase();
            if (!haystack.contains(needle)) return false;
          }
          return true;
        })
        .toList(growable: false);
  }
}
