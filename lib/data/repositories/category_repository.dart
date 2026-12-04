import '../database/app_database.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';

/// Reads and writes the category list.
class CategoryRepository {
  CategoryRepository(this._database);

  final AppDatabase _database;

  Future<List<CategoryModel>> all() async {
    final db = await _database.database;
    final rows = await db.query(
      'categories',
      orderBy: "type ASC, CASE WHEN type = 'income' THEN id END ASC, id ASC",
    );
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<List<CategoryModel>> byType(TransactionType type) async {
    final db = await _database.database;
    final rows = await db.query(
      'categories',
      where: 'type = ?',
      whereArgs: <Object?>[type.dbValue],
      orderBy: 'id ASC',
    );
    return rows.map(CategoryModel.fromMap).toList(growable: false);
  }

  Future<int> insert(CategoryModel category) async {
    final db = await _database.database;
    return db.insert('categories', category.toMap(includeId: false));
  }

  Future<int> update(CategoryModel category) async {
    final db = await _database.database;
    return db.update(
      'categories',
      category.toMap(includeId: false),
      where: 'id = ?',
      whereArgs: <Object?>[category.id],
    );
  }

  /// Fails with a foreign key error if transactions still reference the row.
  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('categories', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<int> count() async {
    final db = await _database.database;
    final rows = await db.rawQuery('SELECT COUNT(*) AS total FROM categories');
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }
}
