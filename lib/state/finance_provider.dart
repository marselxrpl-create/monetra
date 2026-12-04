import 'package:flutter/foundation.dart';

import '../core/utils/app_date.dart';
import '../core/utils/finance_calculator.dart';
import '../data/database/app_database.dart';
import '../data/models/budget_model.dart';
import '../data/models/category_model.dart';
import '../data/models/savings_contribution_model.dart';
import '../data/models/savings_goal_model.dart';
import '../data/models/transaction_model.dart';
import '../data/models/transaction_type.dart';
import '../data/repositories/budget_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/savings_repository.dart';
import '../data/repositories/transaction_repository.dart';

/// Single source of truth for finance data.
///
/// Every mutation writes to SQLite first and then reloads from the database, so
/// what the UI shows is always what is persisted on disk.
class FinanceProvider extends ChangeNotifier {
  FinanceProvider({required AppDatabase database})
    : _database = database,
      _transactionsRepo = TransactionRepository(database),
      _categoriesRepo = CategoryRepository(database),
      _budgetsRepo = BudgetRepository(database),
      _savingsRepo = SavingsRepository(database);

  final AppDatabase _database;
  final TransactionRepository _transactionsRepo;
  final CategoryRepository _categoriesRepo;
  final BudgetRepository _budgetsRepo;
  final SavingsRepository _savingsRepo;

  bool _loading = true;
  String? _error;
  DateTime _period = DateTime(DateTime.now().year, DateTime.now().month);

  List<TransactionModel> _transactions = <TransactionModel>[];
  List<CategoryModel> _categories = <CategoryModel>[];
  List<BudgetModel> _budgets = <BudgetModel>[];
  List<SavingsGoalModel> _goals = <SavingsGoalModel>[];

  bool get isLoading => _loading;
  String? get error => _error;
  DateTime get period => _period;

  List<TransactionModel> get transactions =>
      List<TransactionModel>.unmodifiable(_transactions);
  List<CategoryModel> get categories =>
      List<CategoryModel>.unmodifiable(_categories);

  List<CategoryModel> categoriesOf(TransactionType type) => _categories
      .where((CategoryModel category) => category.type == type)
      .toList(growable: false);

  CategoryModel? categoryById(int id) {
    for (final CategoryModel category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  // ---------------------------------------------------------------- overview

  FinanceTotals get totals => FinanceCalculator.totals(_transactions);

  int get balance => totals.balance;

  FinanceTotals get periodTotals => FinanceCalculator.totals(
    _transactions,
    year: _period.year,
    month: _period.month,
  );

  String get periodLabel => AppDate.monthYear(_period);

  List<TransactionModel> recentTransactions([int count = 5]) =>
      _transactions.take(count).toList(growable: false);

  TransactionModel? transactionById(int id) {
    for (final TransactionModel item in _transactions) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<TransactionModel> search({
    String query = '',
    TransactionType? type,
    int? categoryId,
    DateTime? from,
    DateTime? to,
  }) {
    return FinanceCalculator.filter(
      _transactions,
      query: query,
      type: type,
      categoryId: categoryId,
      from: from,
      to: to,
    );
  }

  Map<int, int> get expenseByCategoryForPeriod =>
      FinanceCalculator.expenseByCategory(
        _transactions,
        year: _period.year,
        month: _period.month,
      );

  List<ChartPoint> get monthlySeries => FinanceCalculator.monthlyCashFlow(
    _transactions,
    months: 6,
    anchor: _period,
  );

  List<ChartPoint> get weeklySeries =>
      FinanceCalculator.dailyCashFlow(_transactions, days: 7);

  // ----------------------------------------------------------------- budgets

  List<BudgetModel> get budgets =>
      FinanceCalculator.applySpending(_budgets, _transactions);

  int get totalBudgetLimit =>
      budgets.fold(0, (int sum, BudgetModel item) => sum + item.amountLimit);

  int get totalBudgetSpent =>
      budgets.fold(0, (int sum, BudgetModel item) => sum + item.spent);

  int get overBudgetCount =>
      budgets.where((BudgetModel item) => item.isOverBudget).length;

  /// Budgets at or above 80% of their limit, excluding ones already exceeded.
  List<BudgetModel> get budgetsNearLimit => budgets
      .where((BudgetModel item) => item.isNearLimit || item.isOverBudget)
      .toList(growable: false);

  // ------------------------------------------------------------------ goals

  List<SavingsGoalModel> get goals => _goals
      .where((SavingsGoalModel goal) => !goal.isArchived)
      .toList(growable: false);

  List<SavingsGoalModel> get archivedGoals => _goals
      .where((SavingsGoalModel goal) => goal.isArchived)
      .toList(growable: false);

  int get totalSaved =>
      goals.fold(0, (int sum, SavingsGoalModel goal) => sum + goal.saved);

  SavingsGoalModel? goalById(int id) {
    for (final SavingsGoalModel goal in _goals) {
      if (goal.id == id) return goal;
    }
    return null;
  }

  Future<List<SavingsContributionModel>> contributionsFor(int goalId) =>
      _savingsRepo.contributions(goalId);

  // ------------------------------------------------------------------ loading

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _refresh();
    } catch (error) {
      _error = error.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Reloads everything from SQLite (used after a backup restore).
  Future<void> refreshAll() async {
    await _refresh();
    notifyListeners();
  }

  Future<void> _refresh() async {
    _transactions = await _transactionsRepo.all();
    _categories = await _categoriesRepo.all();
    _budgets = await _budgetsRepo.forPeriod(_period.month, _period.year);
    _goals = await _savingsRepo.goals(includeArchived: true);
  }

  Future<void> setPeriod(DateTime value) async {
    _period = DateTime(value.year, value.month);
    _budgets = await _budgetsRepo.forPeriod(_period.month, _period.year);
    notifyListeners();
  }

  Future<void> shiftPeriod(int months) =>
      setPeriod(AppDate.addMonths(_period, months));

  // ------------------------------------------------------------- transactions

  Future<void> createTransaction({
    required TransactionType type,
    required int amount,
    required int categoryId,
    required DateTime date,
    String? note,
  }) async {
    assert(amount > 0, 'Amount must be positive');
    final DateTime now = DateTime.now();
    final String? cleanNote = _cleanNote(note);
    await _transactionsRepo.insert(
      TransactionModel(
        type: type,
        amount: amount,
        categoryId: categoryId,
        note: cleanNote,
        transactionDate: AppDate.dateOnly(date),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _refresh();
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _transactionsRepo.update(transaction);
    await _refresh();
    notifyListeners();
  }

  Future<void> deleteTransaction(int id) async {
    await _transactionsRepo.delete(id);
    await _refresh();
    notifyListeners();
  }

  String? _cleanNote(String? note) {
    final String trimmed = (note ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  // ----------------------------------------------------------------- budgets

  Future<void> saveBudget({
    required int categoryId,
    required int amountLimit,
    required int month,
    required int year,
  }) async {
    assert(amountLimit > 0, 'Budget limit must be positive');
    await _budgetsRepo.upsert(
      BudgetModel(
        categoryId: categoryId,
        amountLimit: amountLimit,
        periodMonth: month,
        periodYear: year,
        createdAt: DateTime.now(),
      ),
    );
    _budgets = await _budgetsRepo.forPeriod(_period.month, _period.year);
    notifyListeners();
  }

  Future<void> deleteBudget(int id) async {
    await _budgetsRepo.delete(id);
    _budgets = await _budgetsRepo.forPeriod(_period.month, _period.year);
    notifyListeners();
  }

  // ------------------------------------------------------------------- goals

  Future<int> createGoal({
    required String name,
    required int targetAmount,
    DateTime? targetDate,
  }) async {
    final int id = await _savingsRepo.insertGoal(
      SavingsGoalModel(
        name: name.trim(),
        targetAmount: targetAmount,
        targetDate: targetDate,
        createdAt: DateTime.now(),
      ),
    );
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
    return id;
  }

  Future<void> updateGoal(SavingsGoalModel goal) async {
    await _savingsRepo.updateGoal(goal);
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
  }

  Future<void> setGoalArchived(int goalId, bool archived) async {
    await _savingsRepo.setArchived(goalId, archived);
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
  }

  Future<void> deleteGoal(int goalId) async {
    await _savingsRepo.deleteGoal(goalId);
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
  }

  Future<void> addContribution({
    required int goalId,
    required int amount,
    required DateTime date,
    String? note,
  }) async {
    await _savingsRepo.insertContribution(
      SavingsContributionModel(
        goalId: goalId,
        amount: amount,
        contributionDate: AppDate.dateOnly(date),
        note: _cleanNote(note),
      ),
    );
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
  }

  Future<void> deleteContribution(int contributionId) async {
    await _savingsRepo.deleteContribution(contributionId);
    _goals = await _savingsRepo.goals(includeArchived: true);
    notifyListeners();
  }

  // ------------------------------------------------------------------- reset

  /// Deletes all user data and re-seeds the default categories.
  Future<void> wipeAllData() async {
    await _database.clearUserData();
    _period = DateTime(DateTime.now().year, DateTime.now().month);
    await _refresh();
    notifyListeners();
  }
}
