import '../database/app_database.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';

/// Persistence for income and expense records.
class TransactionRepository {
  TransactionRepository(this._database);

  final AppDatabase _database;

  static const String _selectWithCategory = '''
SELECT t.id, t.type, t.amount, t.category_id, t.note, t.transaction_date,
       t.created_at, t.updated_at,
       c.name AS category_name, c.icon AS category_icon,
       c.color AS category_color
FROM transactions t
INNER JOIN categories c ON c.id = t.category_id
''';

  Future<List<TransactionModel>> all({int? limit}) async {
    final db = await _database.database;
    final String suffix = limit == null ? '' : ' LIMIT $limit';
    final rows = await db.rawQuery(
      '$_selectWithCategory ORDER BY t.transaction_date DESC, t.id DESC$suffix',
    );
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  Future<TransactionModel?> byId(int id) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      '$_selectWithCategory WHERE t.id = ? LIMIT 1',
      <Object?>[id],
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  Future<List<TransactionModel>> byMonth(int year, int month) async {
    final db = await _database.database;
    final String from = '$year-${month.toString().padLeft(2, '0')}-01';
    final String to = '$year-${month.toString().padLeft(2, '0')}-31';
    final rows = await db.rawQuery(
      '$_selectWithCategory WHERE t.transaction_date BETWEEN ? AND ? '
      'ORDER BY t.transaction_date ASC, t.id ASC',
      <Object?>[from, to],
    );
    return rows.map(TransactionModel.fromMap).toList(growable: false);
  }

  /// Inserts and returns the generated row id.
  Future<int> insert(TransactionModel transaction) async {
    final db = await _database.database;
    final DateTime now = DateTime.now();
    final Map<String, Object?> data = transaction.toMap(includeId: false)
      ..['created_at'] = now.toIso8601String()
      ..['updated_at'] = now.toIso8601String();
    return db.insert('transactions', data);
  }

  /// Returns the number of updated rows (0 when the id no longer exists).
  Future<int> update(TransactionModel transaction) async {
    final db = await _database.database;
    final Map<String, Object?> data = transaction.toMap(includeId: false)
      ..['updated_at'] = DateTime.now().toIso8601String();
    return db.update(
      'transactions',
      data,
      where: 'id = ?',
      whereArgs: <Object?>[transaction.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('transactions', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// SQL aggregate, used to cross-check the in-memory totals in tests.
  Future<int> totalByType(TransactionType type) async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM transactions '
      'WHERE type = ?',
      <Object?>[type.dbValue],
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  Future<int> count() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM transactions',
    );
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }
}
