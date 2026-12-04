/// Indonesian date helpers.
///
/// Dates are deliberately formatted here instead of through `intl` so the
/// output is identical on every device and easy to unit test.
class AppDate {
  const AppDate._();

  static const List<String> _months = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _monthsShort = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _weekdays = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  /// `0` = `dd/MM/yyyy`, `1` = `d MMM yyyy`, `2` = `yyyy-MM-dd`.
  static int patternIndex = 1;

  static String monthName(int month) => _months[(month - 1).clamp(0, 11)];

  static String monthShort(int month) => _monthsShort[(month - 1).clamp(0, 11)];

  static String weekdayName(int weekday) =>
      _weekdays[(weekday - 1).clamp(0, 6)];

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime today() => dateOnly(DateTime.now());

  /// Storage key for `transaction_date`: `2026-10-30`.
  static String key(DateTime value) {
    final String month = value.month.toString().padLeft(2, '0');
    final String day = value.day.toString().padLeft(2, '0');
    return '${value.year.toString().padLeft(4, '0')}-$month-$day';
  }

  static DateTime parseKey(String value) {
    final List<String> parts = value
        .trim()
        .split(RegExp(r'[T ]'))
        .first
        .split('-');
    if (parts.length < 3) return DateTime.now();
    return DateTime(
      int.tryParse(parts[0]) ?? 1970,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }

  static DateTime? tryParse(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    final String text = value.toString();
    if (text.isEmpty) return null;
    return DateTime.tryParse(text) ?? _tryParseKey(text);
  }

  static DateTime? _tryParseKey(String text) {
    final List<String> parts = text.split('-');
    if (parts.length != 3) return null;
    final int? year = int.tryParse(parts[0]);
    final int? month = int.tryParse(parts[1]);
    final int? day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  /// `30 Okt 2026`.
  static String short(DateTime value) =>
      '${value.day} ${monthShort(value.month)} ${value.year}';

  /// `Jumat, 30 Oktober 2026`.
  static String long(DateTime value) =>
      '${weekdayName(value.weekday)}, ${value.day} '
      '${monthName(value.month)} ${value.year}';

  /// `Oktober 2026`.
  static String monthYear(DateTime value) =>
      '${monthName(value.month)} ${value.year}';

  /// `Okt 2026`.
  static String monthYearShort(DateTime value) =>
      '${monthShort(value.month)} ${value.year}';

  static String format(DateTime value, {int? pattern}) {
    switch (pattern ?? patternIndex) {
      case 0:
        return '${value.day.toString().padLeft(2, '0')}/'
            '${value.month.toString().padLeft(2, '0')}/${value.year}';
      case 2:
        return key(value);
      case 1:
      default:
        return short(value);
    }
  }

  /// `Hari ini`, `Kemarin`, or a short date.
  static String relativeLabel(DateTime value, {DateTime? now}) {
    final DateTime reference = dateOnly(now ?? DateTime.now());
    final DateTime target = dateOnly(value);
    final int diff = reference.difference(target).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Kemarin';
    if (diff == -1) return 'Besok';
    return short(target);
  }

  /// `14:05`.
  static String clock(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;

  static DateTime startOfMonth(DateTime value) =>
      DateTime(value.year, value.month, 1);

  static DateTime addMonths(DateTime value, int months) {
    final int totalMonths = value.year * 12 + (value.month - 1) + months;
    final int year = totalMonths ~/ 12;
    final int month = totalMonths % 12 + 1;
    final int day = value.day.clamp(1, daysInMonth(year, month));
    return DateTime(year, month, day);
  }

  /// Number of days between two dates, ignoring the time of day.
  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inDays;
}
