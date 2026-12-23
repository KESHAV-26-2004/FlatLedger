/// Date formatting and comparison helpers across the FlatLedger application.
abstract final class AppDateUtils {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats time in 12-hour format with AM/PM (e.g. "11:31 PM").
  static String formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? "PM" : "AM";
    return "$hour:$minute $period";
  }

  /// Formats a DateTime relative to today with both date and time:
  /// - Today: "Today · 11:31 PM"
  /// - Yesterday: "Yesterday · 11:28 PM"
  /// - Current Year: "22 Oct · 11:15 PM"
  /// - Previous Years: "22 Oct 2025 · 11:15 PM"
  static String formatRelativeDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final now = DateTime.now();
    final timeStr = formatTime(dateTime);

    final isToday = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;

    if (isToday) {
      return "Today · $timeStr";
    }

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = local.year == yesterday.year &&
        local.month == yesterday.month &&
        local.day == yesterday.day;

    if (isYesterday) {
      return "Yesterday · $timeStr";
    }

    final monthStr = _months[local.month - 1];

    if (local.year == now.year) {
      return "${local.day} $monthStr · $timeStr";
    }

    return "${local.day} $monthStr ${local.year} · $timeStr";
  }
}
