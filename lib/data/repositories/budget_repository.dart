import '../database/app_database.dart';
import '../models/budget_model.dart';

/// Persistence for monthly per-category budgets.
class BudgetRepository {
  BudgetRepository(this._database);

  final AppDatabase _database;

  static const String _selectWithCategory = '''
SELECT b.id, b.category_id, b.amount_limit, b.period_month, b.period_year,
       b.created_at, c.name AS category_name, c.icon AS category_icon,
       c.color AS category_color
FROM budgets b
INNER JOIN categories c ON c.id = b.category_id
''';

  Future<List<BudgetModel>> forPeriod(int month, int year) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '$_selectWithCategory WHERE b.period_month = ? AND b.period_year = ? '
      'ORDER BY c.name ASC',
      <Object?>[month, year],
    );
    return rows.map(BudgetModel.fromMap).toList(growable: false);
  }

  Future<BudgetModel?> find(int categoryId, int month, int year) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '$_selectWithCategory WHERE b.category_id = ? AND b.period_month = ? '
      'AND b.period_year = ? LIMIT 1',
      <Object?>[categoryId, month, year],
    );
    if (rows.isEmpty) return null;
    return BudgetModel.fromMap(rows.first);
  }

  /// Updates the limit when the category already has a budget for the period,
  /// otherwise inserts a new row.
  Future<int> upsert(BudgetModel budget) async {
    final db = await _database.database;
    final BudgetModel? existing = await find(
      budget.categoryId,
      budget.periodMonth,
      budget.periodYear,
    );
    if (existing != null) {
      await db.update(
        'budgets',
        <String, Object?>{'amount_limit': budget.amountLimit},
        where: 'id = ?',
        whereArgs: <Object?>[existing.id],
      );
      return existing.id;
    }
    return db.insert('budgets', budget.toMap(includeId: false));
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('budgets', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<int> totalLimit(int month, int year) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_limit), 0) AS total FROM budgets '
      'WHERE period_month = ? AND period_year = ?',
      <Object?>[month, year],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }
}
