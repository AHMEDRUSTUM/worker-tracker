class DailyReport {
  final String id;              // workerId_yyyymmdd
  final String workerId;
  final int yyyymmdd;           // مثل 20250815
  final int effectiveSeconds;   // مجموع وقت اليوم
  final int sessionsCount;      // عدد الجلسات
  final DateTime? updatedAt;

  const DailyReport({
    required this.id,
    required this.workerId,
    required this.yyyymmdd,
    required this.effectiveSeconds,
    required this.sessionsCount,
    required this.updatedAt,
  });
}
