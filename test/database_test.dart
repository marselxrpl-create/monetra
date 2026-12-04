import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monetra/data/database/app_database.dart';
import 'package:monetra/data/models/budget_model.dart';
import 'package:monetra/data/models/category_model.dart';
import 'package:monetra/data/models/savings_contribution_model.dart';
import 'package:monetra/data/models/savings_goal_model.dart';
import 'package:monetra/data/models/transaction_model.dart';
import 'package:monetra/data/models/transaction_type.dart';
import 'package:monetra/data/repositories/budget_repository.dart';
import 'package:monetra/data/repositories/category_repository.dart';
import 'package:monetra/data/repositories/savings_repository.dart';
import 'package:monetra/data/repositories/settings_repository.dart';
import 'package:monetra/data/repositories/transaction_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

TransactionModel _transaction({
  TransactionType type = TransactionType.expense,
  int amount = 25000,
  required int categoryId,
  DateTime? date,
  String? note,
}) {
  final DateTime when = date ?? DateTime(2026, 10, 30);
  return TransactionModel(
    type: type,
    amount: amount,
    categoryId: categoryId,
    note: note,
    transactionDate: when,
    createdAt: when,
    updatedAt: when,
  );
}

void main() {
  sqfliteFfiInit();

  late Directory workDir;
  late String dbPath;
  late AppDatabase database;

  setUp(() async {
    workDir = await Directory.systemTemp.createTemp('monetra_test');
    dbPath = p.join(workDir.path, 'monetra.db');
    database = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
  });

  tearDown(() async {
    await database.close();
    if (workDir.existsSync()) {
      await workDir.delete(recursive: true);
    }
  });

  Future<CategoryModel> expenseCategory(TransactionRepository repo) async {
    final List<CategoryModel> categories = await CategoryRepository(database)
        .byType(TransactionType.expense);
    return categories.first;
  }

  test('creates schema and seeds default categories', () async {
    final List<CategoryModel> categories = await CategoryRepository(database)
        .all();
    expect(categories.length, 14);
    expect(
      categories
          .where((CategoryModel c) => c.type == TransactionType.income)
          .length,
      6,
    );
    expect(
      categories
          .where((CategoryModel c) => c.type == TransactionType.expense)
          .length,
      8,
    );
    expect(categories.every((CategoryModel c) => c.isDefault), isTrue);
  });

  test('inserts and reads a transaction with its category', () async {
    final TransactionRepository repo = TransactionRepository(database);
    final CategoryModel category = await expenseCategory(repo);

    final int id = await repo.insert(
      _transaction(categoryId: category.id, amount: 45000, note: 'Makan siang'),
    );

    expect(id, greaterThan(0));
    final List<TransactionModel> stored = await repo.all();
    expect(stored.length, 1);
    expect(stored.single.amount, 45000);
    expect(stored.single.note, 'Makan siang');
    expect(stored.single.categoryName, category.name);
    expect(stored.single.type, TransactionType.expense);
  });

  test('updates and deletes a transaction', () async {
    final TransactionRepository repo = TransactionRepository(database);
    final CategoryModel category = await expenseCategory(repo);
    final int id = await repo.insert(_transaction(categoryId: category.id));

    final TransactionModel? saved = await repo.byId(id);
    expect(saved, isNotNull);
    final int updated = await repo.update(
      saved!.copyWith(amount: 99000, note: 'Diperbarui'),
    );
    expect(updated, 1);

    final TransactionModel? after = await repo.byId(id);
    expect(after!.amount, 99000);
    expect(after.note, 'Diperbarui');

    expect(await repo.delete(id), 1);
    expect(await repo.count(), 0);
  });

  test('computes totals per type in SQL', () async {
    final TransactionRepository repo = TransactionRepository(database);
    final CategoryRepository categories = CategoryRepository(database);
    final CategoryModel income = (await categories.byType(
      TransactionType.income,
    )).first;
    final CategoryModel expense = (await categories.byType(
      TransactionType.expense,
    )).first;

    await repo.insert(
      _transaction(
        type: TransactionType.income,
        amount: 1000000,
        categoryId: income.id,
      ),
    );
    await repo.insert(
      _transaction(
        type: TransactionType.income,
        amount: 500000,
        categoryId: income.id,
      ),
    );
    await repo.insert(
      _transaction(
        type: TransactionType.expense,
        amount: 125000,
        categoryId: expense.id,
      ),
    );

    expect(await repo.totalByType(TransactionType.income), 1500000);
    expect(await repo.totalByType(TransactionType.expense), 125000);
  });

  test('rejects transactions with an unknown category', () async {
    final TransactionRepository repo = TransactionRepository(database);
    expect(
      () => repo.insert(_transaction(categoryId: 9999)),
      throwsA(anything),
    );
  });

  test('data survives closing and reopening the database', () async {
    final TransactionRepository repo = TransactionRepository(database);
    final CategoryModel category = await expenseCategory(repo);
    await repo.insert(_transaction(categoryId: category.id, amount: 77777));

    await database.close();
    database = AppDatabase(factory: databaseFactoryFfi, path: dbPath);

    final TransactionRepository reopened = TransactionRepository(database);
    final List<TransactionModel> stored = await reopened.all();
    expect(stored.length, 1);
    expect(stored.single.amount, 77777);
  });

  test('budgets upsert per category and period', () async {
    final BudgetRepository repo = BudgetRepository(database);
    final TransactionRepository payments = TransactionRepository(database);
    final CategoryModel category = await expenseCategory(payments);

    await repo.upsert(
      BudgetModel(
        categoryId: category.id,
        amountLimit: 500000,
        periodMonth: 10,
        periodYear: 2026,
        createdAt: DateTime(2026, 10, 1),
      ),
    );
    await repo.upsert(
      BudgetModel(
        categoryId: category.id,
        amountLimit: 750000,
        periodMonth: 10,
        periodYear: 2026,
        createdAt: DateTime(2026, 10, 2),
      ),
    );

    final List<BudgetModel> budgets = await repo.forPeriod(10, 2026);
    expect(budgets.length, 1);
    expect(budgets.single.amountLimit, 750000);
    expect(budgets.single.categoryName, category.name);
    expect(await repo.totalLimit(10, 2026), 750000);
    expect((await repo.forPeriod(11, 2026)), isEmpty);
  });

  test(
    'savings goals accumulate contributions and cascade on delete',
    () async {
      final SavingsRepository repo = SavingsRepository(database);
      final int goalId = await repo.insertGoal(
        SavingsGoalModel(
          name: 'Beli laptop',
          targetAmount: 12000000,
          targetDate: DateTime(2027, 1, 1),
          createdAt: DateTime(2026, 10, 30),
        ),
      );

      await repo.insertContribution(
        SavingsContributionModel(
          goalId: goalId,
          amount: 2000000,
          contributionDate: DateTime(2026, 10, 30),
          note: 'Gaji Oktober',
        ),
      );
      await repo.insertContribution(
        SavingsContributionModel(
          goalId: goalId,
          amount: 1500000,
          contributionDate: DateTime(2026, 11, 5),
        ),
      );

      final SavingsGoalModel? goal = await repo.goalById(goalId);
      expect(goal, isNotNull);
      expect(goal!.saved, 3500000);
      expect(goal.progress, closeTo(3500000 / 12000000, 0.0001));
      expect(goal.remaining, 8500000);
      expect(await repo.totalSaved(goalId), 3500000);
      expect((await repo.contributions(goalId)).length, 2);

      await repo.setArchived(goalId, true);
      expect(await repo.goals(), isEmpty);
      expect(
        (await repo.goals(includeArchived: true)).single.isArchived,
        isTrue,
      );

      await repo.deleteGoal(goalId);
      expect(await repo.goals(includeArchived: true), isEmpty);
      expect(await repo.contributions(goalId), isEmpty);
    },
  );

  test('settings persist as key value pairs', () async {
    final SettingsRepository repo = SettingsRepository(database);
    await repo.put(SettingsRepository.keyNickname, 'Marsel');
    await repo.put(SettingsRepository.keyThemeMode, 'dark');
    expect(await repo.get(SettingsRepository.keyNickname), 'Marsel');

    await repo.put(SettingsRepository.keyThemeMode, 'light');
    final Map<String, String> all = await repo.loadAll();
    expect(all[SettingsRepository.keyThemeMode], 'light');

    await repo.remove(SettingsRepository.keyNickname);
    expect(await repo.get(SettingsRepository.keyNickname), isNull);
  });

  test(
    'clearUserData wipes transactions but keeps default categories',
    () async {
      final TransactionRepository repo = TransactionRepository(database);
      final CategoryModel category = await expenseCategory(repo);
      await repo.insert(_transaction(categoryId: category.id));

      await database.clearUserData();

      expect(await repo.count(), 0);
      final List<CategoryModel> categories = await CategoryRepository(database)
          .all();
      expect(categories.length, 14);
      expect(await SettingsRepository(database).loadAll(), isEmpty);
    },
  );
}
