class TimeUtils {
  static String two(int v) => v.toString().padLeft(2, '0');

  /// HH:MM من عدد الثواني
  static String formatHmFromSeconds(int seconds) {
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return '${two(h)}:${two(m)}';
  }

  /// HH:MM:SS من عدد الثواني (للمؤقت الحي)
  static String formatHmsFromSeconds(int seconds) {
    final d = Duration(seconds: seconds);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return '${two(h)}:${two(m)}:${two(s)}';
  }

  /// هل التاريخان في نفس اليوم؟
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// هل التاريخ ضمن آخر [days] يومًا من لحظة [now]؟
  static bool isWithinLastDays(DateTime date, int days, DateTime now) =>
      date.isAfter(now.subtract(Duration(days: days)));
}
