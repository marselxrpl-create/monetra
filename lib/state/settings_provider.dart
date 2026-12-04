import 'package:flutter/material.dart';

import '../core/utils/app_date.dart';
import '../core/utils/money.dart';
import '../data/database/app_database.dart';
import '../data/repositories/settings_repository.dart';
import '../services/notification_service.dart';
import '../services/pin_service.dart';

/// User preferences, persisted in the `app_settings` table.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider({
    required AppDatabase database,
    NotificationService? notifications,
  }) : _repository = SettingsRepository(database),
       _notifications = notifications ?? NotificationService.instance;

  final SettingsRepository _repository;
  final NotificationService _notifications;

  bool _loaded = false;
  String _nickname = '';
  String? _photoPath;
  ThemeMode _themeMode = ThemeMode.system;
  String _currencySymbol = 'Rp';
  int _dateFormat = 1;
  bool _hideBalance = false;
  bool _onboardingDone = false;
  bool _pinEnabled = false;
  String? _pinHash;
  bool _notifyTransactions = true;
  bool _notifyBudget = true;
  bool _notifyWeekly = false;
  bool _notifyGoal = false;
  int _reminderHour = 20;
  int _reminderMinute = 0;

  bool get isLoaded => _loaded;
  String get nickname => _nickname;
  String? get photoPath => _photoPath;
  ThemeMode get themeMode => _themeMode;
  String get currencySymbol => _currencySymbol;
  int get dateFormat => _dateFormat;
  bool get hideBalance => _hideBalance;
  bool get onboardingDone => _onboardingDone;
  bool get pinEnabled => _pinEnabled;
  String? get pinHash => _pinHash;
  bool get notifyTransactions => _notifyTransactions;
  bool get notifyBudget => _notifyBudget;
  bool get notifyWeekly => _notifyWeekly;
  bool get notifyGoal => _notifyGoal;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  bool get anyNotificationEnabled =>
      _notifyTransactions || _notifyBudget || _notifyWeekly || _notifyGoal;

  String get reminderLabel =>
      '${_reminderHour.toString().padLeft(2, '0')}:'
      '${_reminderMinute.toString().padLeft(2, '0')}';

  /// Greeting used on the dashboard. Empty when no nickname is set.
  String get displayName =>
      _nickname.trim().isEmpty ? 'Sahabat Monetra' : _nickname.trim();

  static const List<String> currencyOptions = <String>['Rp', 'IDR ', ''];

  Future<void> load() async {
    final Map<String, String> values = await _repository.loadAll();
    _nickname = values[SettingsRepository.keyNickname] ?? '';
    _photoPath = _emptyToNull(values[SettingsRepository.keyPhotoPath]);
    _themeMode = _themeFrom(values[SettingsRepository.keyThemeMode]);
    _currencySymbol = values[SettingsRepository.keyCurrencySymbol] ?? 'Rp';
    _dateFormat =
        int.tryParse(values[SettingsRepository.keyDateFormat] ?? '') ?? 1;
    _hideBalance = values[SettingsRepository.keyHideBalance] == 'true';
    _onboardingDone = values[SettingsRepository.keyOnboardingDone] == 'true';
    _pinEnabled = values[SettingsRepository.keyPinEnabled] == 'true';
    _pinHash = _emptyToNull(values[SettingsRepository.keyPinHash]);
    _notifyTransactions =
        values[SettingsRepository.keyNotifyTransactions] != 'false';
    _notifyBudget = values[SettingsRepository.keyNotifyBudget] != 'false';
    _notifyWeekly = values[SettingsRepository.keyNotifyWeekly] == 'true';
    _notifyGoal = values[SettingsRepository.keyNotifyGoal] == 'true';
    _reminderHour =
        int.tryParse(values[SettingsRepository.keyReminderHour] ?? '') ?? 20;
    _reminderMinute =
        int.tryParse(values[SettingsRepository.keyReminderMinute] ?? '') ?? 0;
    _loaded = true;
    _applyFormatting();
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    notifyListeners();
    await _repository.put(SettingsRepository.keyOnboardingDone, 'true');
  }

  Future<void> setNickname(String value) async {
    _nickname = value.trim();
    notifyListeners();
    await _repository.put(SettingsRepository.keyNickname, _nickname);
  }

  Future<void> setPhotoPath(String? path) async {
    _photoPath = path;
    notifyListeners();
    if (path == null || path.isEmpty) {
      await _repository.remove(SettingsRepository.keyPhotoPath);
    } else {
      await _repository.put(SettingsRepository.keyPhotoPath, path);
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _repository.put(SettingsRepository.keyThemeMode, mode.name);
  }

  Future<void> setCurrencySymbol(String symbol) async {
    _currencySymbol = symbol;
    _applyFormatting();
    notifyListeners();
    await _repository.put(SettingsRepository.keyCurrencySymbol, symbol);
  }

  Future<void> setDateFormat(int index) async {
    _dateFormat = index;
    _applyFormatting();
    notifyListeners();
    await _repository.put(SettingsRepository.keyDateFormat, index.toString());
  }

  Future<void> setHideBalance(bool value) async {
    _hideBalance = value;
    notifyListeners();
    await _repository.put(SettingsRepository.keyHideBalance, value.toString());
  }

  Future<void> toggleNotifications({
    bool? transactions,
    bool? budget,
    bool? weekly,
    bool? goal,
  }) async {
    _notifyTransactions = transactions ?? _notifyTransactions;
    _notifyBudget = budget ?? _notifyBudget;
    _notifyWeekly = weekly ?? _notifyWeekly;
    _notifyGoal = goal ?? _notifyGoal;
    notifyListeners();
    await _repository.putAll(<String, String>{
      SettingsRepository.keyNotifyTransactions: _notifyTransactions.toString(),
      SettingsRepository.keyNotifyBudget: _notifyBudget.toString(),
      SettingsRepository.keyNotifyWeekly: _notifyWeekly.toString(),
      SettingsRepository.keyNotifyGoal: _notifyGoal.toString(),
    });
    await _syncNotifications();
  }

  Future<void> setReminderTime(int hour, int minute) async {
    _reminderHour = hour.clamp(0, 23);
    _reminderMinute = minute.clamp(0, 59);
    notifyListeners();
    await _repository.putAll(<String, String>{
      SettingsRepository.keyReminderHour: _reminderHour.toString(),
      SettingsRepository.keyReminderMinute: _reminderMinute.toString(),
    });
    await _syncNotifications();
  }

  Future<void> setPin(String pin) async {
    final String hash = PinService.hash(pin);
    _pinEnabled = true;
    _pinHash = hash;
    notifyListeners();
    await _repository.putAll(<String, String>{
      SettingsRepository.keyPinEnabled: 'true',
      SettingsRepository.keyPinHash: hash,
    });
  }

  Future<void> removePin() async {
    _pinEnabled = false;
    _pinHash = null;
    notifyListeners();
    await _repository.put(SettingsRepository.keyPinEnabled, 'false');
    await _repository.remove(SettingsRepository.keyPinHash);
  }

  bool verifyPin(String pin) {
    final String? hash = _pinHash;
    if (hash == null) return true;
    return PinService.matches(pin, hash);
  }

  /// Reschedules local reminders from the current settings.
  Future<void> syncNotifications() => _syncNotifications();

  Future<void> _syncNotifications() async {
    await _notifications.applyReminders(
      transactions: _notifyTransactions,
      budget: _notifyBudget,
      weekly: _notifyWeekly,
      goal: _notifyGoal,
      hour: _reminderHour,
      minute: _reminderMinute,
    );
  }

  void _applyFormatting() {
    Money.symbol = _currencySymbol;
    AppDate.patternIndex = _dateFormat;
  }

  static String? _emptyToNull(String? value) =>
      value == null || value.isEmpty ? null : value;

  static ThemeMode _themeFrom(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
