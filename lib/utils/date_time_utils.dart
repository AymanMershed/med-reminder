import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// Date and time formatting and calculation helpers.
class DateTimeUtils {
  DateTimeUtils._();

  static String get _localeCode => Get.locale?.languageCode ?? 'ar';

  static String formatDate(DateTime dt) {
    return DateFormat('yyyy/MM/dd', _localeCode).format(dt);
  }

  static String formatFullDate(DateTime dt) {
    return DateFormat('EEEE، d MMMM yyyy', _localeCode).format(dt);
  }

  static String formatTime(DateTime dt) {
    return DateFormat('hh:mm a', _localeCode).format(dt);
  }

  static String formatTime24(DateTime dt) {
    return DateFormat('HH:mm', 'en').format(dt);
  }

  static String formatDateTime(DateTime dt) {
    return '${formatDate(dt)} • ${formatTime(dt)}';
  }

  static String dateKey(DateTime dt) {
    return DateFormat('yyyy-MM-dd', 'en').format(dt);
  }

  static DateTime startOfDay(DateTime dt) {
    return DateTime(dt.year, dt.month, dt.day);
  }

  static DateTime endOfDay(DateTime dt) {
    return DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);
  }

  static String getGreetingKey(DateTime now) {
    final hour = now.hour;
    if (hour < 12) return 'good_morning';
    if (hour < 17) return 'good_afternoon';
    return 'good_evening';
  }

  /// Human-readable remaining or late duration string.
  static String formatDurationShort(Duration d, {bool isArabic = true}) {
    final abs = d.abs();
    final hours = abs.inHours;
    final minutes = abs.inMinutes.remainder(60);

    if (isArabic) {
      if (hours > 0 && minutes > 0) return '$hours س و $minutes د';
      if (hours > 0) return '$hours ساعة';
      return '$minutes دقيقة';
    } else {
      if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
      if (hours > 0) return '${hours}h';
      return '${minutes}m';
    }
  }
}
