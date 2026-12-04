import '../database/app_database.dart';
import '../models/savings_contribution_model.dart';
import '../models/savings_goal_model.dart';

/// Persistence for savings goals and their contributions.
class SavingsRepository {
  SavingsRepository(this._database);

  final AppDatabase _database;

  static const String _selectGoals = '''
SELECT g.id, g.name, g.target_amount, g.target_date, g.is_archived,
       g.created_at,
       COALESCE((SELECT SUM(c.amount) FROM savings_contributions c
                 WHERE c.goal_id = g.id), 0) AS saved
FROM savings_goals g
''';

  Future<List<SavingsGoalModel>> goals({bool includeArchived = false}) async {
    final db = await _database.database;
    final String where = includeArchived ? '' : 'WHERE g.is_archived = 0 ';
    final rows = await db.rawQuery(
      '$_selectGoals $where ORDER BY g.is_archived ASC, g.created_at DESC',
    );
    return rows.map(SavingsGoalModel.fromMap).toList(growable: false);
  }

  Future<SavingsGoalModel?> goalById(int id) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '$_selectGoals WHERE g.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) return null;
    return SavingsGoalModel.fromMap(rows.first);
  }

  Future<int> insertGoal(SavingsGoalModel goal) async {
    final db = await _database.database;
    return db.insert('savings_goals', goal.toMap(includeId: false));
  }

  Future<int> updateGoal(SavingsGoalModel goal) async {
    final db = await _database.database;
    return db.update(
      'savings_goals',
      goal.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: <Object?>[goal.id],
    );
  }

  Future<int> setArchived(int goalId, bool archived) async {
    final db = await _database.database;
    return db.update(
      'savings_goals',
      <String, Object?>{'is_archived': archived ? 1 : 0},
      where: 'id = ?',
      whereArgs: <Object?>[goalId],
    );
  }

  /// Contributions are removed by the `ON DELETE CASCADE` foreign key.
  Future<int> deleteGoal(int goalId) async {
    final db = await _database.database;
    return db.delete(
      'savings_goals',
      where: 'id = ?',
      whereArgs: <Object?>[goalId],
    );
  }

  Future<List<SavingsContributionModel>> contributions(int goalId) async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_contributions',
      where: 'goal_id = ?',
      whereArgs: <Object?>[goalId],
      orderBy: 'contribution_date DESC, id DESC',
    );
    return rows.map(SavingsContributionModel.fromMap).toList(growable: false);
  }

  Future<List<SavingsContributionModel>> allContributions() async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_contributions',
      orderBy: 'contribution_date DESC, id DESC',
    );
    return rows.map(SavingsContributionModel.fromMap).toList(growable: false);
  }

  Future<int> insertContribution(SavingsContributionModel contribution) async {
    final db = await _database.database;
    return db.insert(
      'savings_contributions',
      contribution.toMap(includeId: false),
    );
  }

  Future<int> deleteContribution(int id) async {
    final db = await _database.database;
    return db.delete(
      'savings_contributions',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<int> totalSaved(int goalId) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM savings_contributions '
      'WHERE goal_id = ?',
      <Object?>[goalId],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }
}
