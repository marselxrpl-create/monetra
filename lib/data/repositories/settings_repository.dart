import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

/// Key/value persistence for app settings backed by the `app_settings` table.
class SettingsRepository {
  SettingsRepository(this._database);

  final AppDatabase _database;

  static const String keyNickname = 'nickname';
  static const String keyPhotoPath = 'photo_path';
  static const String keyThemeMode = 'theme_mode';
  static const String keyCurrencySymbol = 'currency_symbol';
  static const String keyDateFormat = 'date_format';
  static const String keyHideBalance = 'hide_balance';
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyPinEnabled = 'pin_enabled';
  static const String keyPinHash = 'pin_hash';
  static const String keyNotifyTransactions = 'notify_transactions';
  static const String keyNotifyBudget = 'notify_budget';
  static const String keyNotifyWeekly = 'notify_weekly';
  static const String keyNotifyGoal = 'notify_goal';
  static const String keyReminderHour = 'reminder_hour';
  static const String keyReminderMinute = 'reminder_minute';

  Future<Map<String, String>> loadAll() async {
    final db = await _database.database;
    final rows = await db.query('app_settings');
    return <String, String>{
      for (final row in rows)
        row['key'] as String: row['value'] as String? ?? '',
    };
  }

  Future<String?> get(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'app_settings',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> put(String key, String value) async {
    final db = await _database.database;
    await db.insert('app_settings', <String, Object?>{
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> putAll(Map<String, String> values) async {
    if (values.isEmpty) return;
    final db = await _database.database;
    final Batch batch = db.batch();
    values.forEach((String key, String value) {
      batch.insert('app_settings', <String, Object?>{
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }

  Future<void> remove(String key) async {
    final db = await _database.database;
    await db.delete(
      'app_settings',
      where: 'key = ?',
      whereArgs: <Object?>[key],
    );
  }
}
