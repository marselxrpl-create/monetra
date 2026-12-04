import 'package:sqflite/sqflite.dart';

import '../../core/constants/default_categories.dart';
import '../models/category_model.dart';
import 'platform_database.dart';

/// Owns the local SQLite database.
///
/// The connection is created once and reused. Schema upgrades go through
/// [_migrations] so future versions can extend the database without deleting
/// the user's data.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? path})
    : _factory = factory ?? platformDatabaseFactory,
      _customPath = path;

  static final AppDatabase instance = AppDatabase();

  static const String fileName = 'monetra.db';
  static const int schemaVersion = 1;

  final DatabaseFactory _factory;
  final String? _customPath;

  Database? _db;
  Future<Database>? _opening;

  /// Tables created in schema version 1.
  static const List<String> tables = <String>[
    'categories',
    'transactions',
    'budgets',
    'savings_goals',
    'savings_contributions',
    'app_settings',
  ];

  /// Runs one migration step per version bump. Empty for the first release;
  /// add `_migrations[2] = (db) async { ... }` and bump [schemaVersion] later.
  static final Map<int, Future<void> Function(Database db)> _migrations =
      <int, Future<void> Function(Database db)>{};

  Future<String> get path async =>
      _customPath ?? await platformDatabasePath(fileName);

  Future<Database> get database {
    final Database? open = _db;
    if (open != null && open.isOpen) return Future<Database>.value(open);
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  Future<Database> _open() async {
    final String file = await path;
    final Database db = await _factory.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onDowngrade: (Database db, int oldVersion, int newVersion) async {
          throw StateError(
            'Versi database ($newVersion) lebih lama dari versi aplikasi '
            '($oldVersion). Pasang ulang aplikasi versi terbaru.',
          );
        },
      ),
    );
    _db = db;
    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    final Batch batch = db.batch();
    for (final String statement in _schema) {
      batch.execute(statement);
    }
    await batch.commit(noResult: true);
    await seedDefaultCategories(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (int version = oldVersion + 1; version <= newVersion; version++) {
      final Future<void> Function(Database db)? migration =
          _migrations[version];
      if (migration != null) {
        await migration(db);
      }
    }
  }

  /// Inserts the built-in categories if they are missing.
  static Future<void> seedDefaultCategories(DatabaseExecutor db) async {
    final List<Map<String, Object?>> existing = await db.query(
      'categories',
      columns: <String>['name', 'type'],
    );
    final Set<String> seen = existing
        .map((Map<String, Object?> row) => '${row['type']}:${row['name']}')
        .toSet();
    final Batch batch = db.batch();
    for (final CategoryModel category in DefaultCategories.all) {
      final String signature = '${category.type.dbValue}:${category.name}';
      if (seen.contains(signature)) continue;
      batch.insert(
        'categories',
        category.toMap(includeId: false),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Deletes every user record and restores the default categories.
  /// Used by "Hapus seluruh data" in Settings.
  Future<void> clearUserData() async {
    final Database db = await database;
    await db.transaction((Transaction txn) async {
      await txn.delete('savings_contributions');
      await txn.delete('savings_goals');
      await txn.delete('budgets');
      await txn.delete('transactions');
      await txn.delete('app_settings');
    });
    await seedDefaultCategories(db);
  }

  /// Closes the connection; needed before replacing the database file on restore.
  Future<void> close() async {
    final Database? db = _db;
    _db = null;
    _opening = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  static const List<String> _schema = <String>[
    '''
    CREATE TABLE categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
      icon TEXT NOT NULL,
      color INTEGER NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE UNIQUE INDEX idx_categories_type_name
      ON categories (type, name)
    ''',
    '''
    CREATE TABLE transactions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
      amount INTEGER NOT NULL CHECK (amount > 0),
      category_id INTEGER NOT NULL,
      note TEXT,
      transaction_date TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
    )
    ''',
    'CREATE INDEX idx_transactions_date ON transactions (transaction_date)',
    'CREATE INDEX idx_transactions_type ON transactions (type)',
    'CREATE INDEX idx_transactions_category ON transactions (category_id)',
    '''
    CREATE TABLE budgets (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      category_id INTEGER NOT NULL,
      amount_limit INTEGER NOT NULL CHECK (amount_limit > 0),
      period_month INTEGER NOT NULL CHECK (period_month BETWEEN 1 AND 12),
      period_year INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE UNIQUE INDEX idx_budgets_period
      ON budgets (category_id, period_month, period_year)
    ''',
    '''
    CREATE TABLE savings_goals (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      target_amount INTEGER NOT NULL CHECK (target_amount > 0),
      target_date TEXT,
      is_archived INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE savings_contributions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      goal_id INTEGER NOT NULL,
      amount INTEGER NOT NULL CHECK (amount > 0),
      contribution_date TEXT NOT NULL,
      note TEXT,
      FOREIGN KEY (goal_id) REFERENCES savings_goals (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE INDEX idx_contributions_goal
      ON savings_contributions (goal_id)
    ''',
    '''
    CREATE TABLE app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
    ''',
  ];
}
