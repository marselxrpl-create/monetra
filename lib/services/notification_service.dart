import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules the local reminders for Monetra.
///
/// Notifications are best-effort: if the platform plugin is unavailable (for
/// example in a unit test), every method fails silently instead of crashing.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String channelId = 'monetra_reminders';
  static const String channelName = 'Pengingat Monetra';
  static const String channelDescription =
      'Pengingat mencatat transaksi, memeriksa anggaran, evaluasi mingguan, '
      'dan target tabungan.';

  static const int _transactionId = 1001;
  static const int _budgetId = 1002;
  static const int _weeklyId = 1003;
  static const int _goalId = 1004;

  Future<void> init() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
      } catch (_) {
        // Keep the default local location when the zone is unknown.
      }
      const AndroidInitializationSettings android =
          AndroidInitializationSettings('ic_notification');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
      _initialized = true;
    } catch (error) {
      debugPrint('NotificationService.init failed: $error');
    }
  }

  /// Asks Android 13+ for POST_NOTIFICATIONS permission.
  Future<bool> requestPermission() async {
    await init();
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final bool? granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (error) {
      debugPrint('NotificationService.requestPermission failed: $error');
      return false;
    }
  }

  Future<void> cancelAll() async {
    await init();
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('NotificationService.cancelAll failed: $error');
    }
  }

  /// Rebuilds all scheduled reminders from the user's settings.
  Future<void> applyReminders({
    required bool transactions,
    required bool budget,
    required bool weekly,
    required bool goal,
    required int hour,
    required int minute,
  }) async {
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();

      if (transactions) {
        await _scheduleDaily(
          id: _transactionId,
          hour: hour,
          minute: minute,
          title: 'Catat transaksi hari ini',
          body:
              'Luangkan satu menit untuk mencatat pemasukan dan '
              'pengeluaranmu hari ini.',
        );
      }
      if (budget) {
        await _scheduleDaily(
          id: _budgetId,
          hour: 20,
          minute: 0,
          title: 'Periksa anggaran bulan ini',
          body:
              'Lihat sisa anggaran kategori agar pengeluaran tetap terkendali.',
        );
      }
      if (weekly) {
        await _scheduleWeekly(
          id: _weeklyId,
          weekday: DateTime.saturday,
          hour: 9,
          minute: 0,
          title: 'Evaluasi keuangan mingguan',
          body: 'Sempatkan meninjau pemasukan dan pengeluaran minggu ini.',
        );
      }
      if (goal) {
        await _scheduleMonthly(
          id: _goalId,
          dayOfMonth: 1,
          hour: 10,
          minute: 0,
          title: 'Cek progres target tabungan',
          body: 'Tambahkan kontribusi agar target tabunganmu makin dekat.',
        );
      }
    } catch (error) {
      debugPrint('NotificationService.applyReminders failed: $error');
    }
  }

  NotificationDetails get _details => const NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
    ),
  );

  Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _zonedSchedule(
      id: id,
      title: title,
      body: body,
      date: _nextDaily(hour, minute),
      match: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _zonedSchedule(
      id: id,
      title: title,
      body: body,
      date: _nextWeekday(weekday, hour, minute),
      match: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  Future<void> _scheduleMonthly({
    required int id,
    required int dayOfMonth,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    await _zonedSchedule(
      id: id,
      title: title,
      body: body,
      date: _nextDayOfMonth(dayOfMonth, hour, minute),
      match: DateTimeComponents.dayOfMonthAndTime,
    );
  }

  Future<void> _zonedSchedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime date,
    required DateTimeComponents match,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: date,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: match,
    );
  }

  tz.TZDateTime _nextDaily(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextWeekday(int weekday, int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    for (int attempt = 0; attempt < 8; attempt++) {
      if (scheduled.weekday == weekday && scheduled.isAfter(now)) {
        return scheduled;
      }
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextDayOfMonth(int dayOfMonth, int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      dayOfMonth,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month + 1,
        dayOfMonth,
        hour,
        minute,
      );
    }
    return scheduled;
  }
}
