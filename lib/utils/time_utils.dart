import 'package:intl/intl.dart';

class TimeUtils {
  static const List<String> weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> weekdayShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static String formatDateKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static DateTime parseDateKey(String dateKey) {
    return DateTime.parse(dateKey);
  }

  static String formatDisplayDate(String dateKey) {
    final dt = DateTime.tryParse(dateKey);
    if (dt == null) return dateKey;
    return DateFormat('EEE, dd MMM yyyy').format(dt);
  }

  static String formatShortDate(String dateKey) {
    final dt = DateTime.tryParse(dateKey);
    if (dt == null) return dateKey;
    return DateFormat('dd MMM').format(dt);
  }

  static String formatMinutes(int minutesFromMidnight) {
    final clamped = minutesFromMidnight.clamp(0, 1439);
    final hour24 = clamped ~/ 60;
    final minute = clamped % 60;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final hStr = hour12.toString().padLeft(2, '0');
    final mStr = minute.toString().padLeft(2, '0');
    return '$hStr:$mStr $period';
  }

  static String formatTimeRange(int startMinutes, int endMinutes) {
    return '${formatMinutes(startMinutes)} – ${formatMinutes(endMinutes)}';
  }

  static int minutesFromDateTime(DateTime dt) => dt.hour * 60 + dt.minute;

  static String dayName(int dayOfWeek) {
    if (dayOfWeek < 1 || dayOfWeek > 7) return 'Day $dayOfWeek';
    return weekdayNames[dayOfWeek - 1];
  }

  static String dayShort(int dayOfWeek) {
    if (dayOfWeek < 1 || dayOfWeek > 7) return 'D$dayOfWeek';
    return weekdayShort[dayOfWeek - 1];
  }
}
