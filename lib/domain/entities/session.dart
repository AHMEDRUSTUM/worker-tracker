// lib/domain/entities/session.dart
enum SessionState { running, paused, ended }

class Session {
  final String id;
  final String workerId;      // = uid
  final String siteId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int effectiveSeconds; // مجموع الثواني داخل النطاق فقط

  // حقول تشغيل/إيقاف حديثة (للحساب الذري)
  final DateTime? lastResumedAt;
  final DateTime? lastPausedAt;
  final SessionState state;

  const Session({
    required this.id,
    required this.workerId,
    required this.siteId,
    required this.startedAt,
    required this.endedAt,
    required this.effectiveSeconds,
    required this.lastResumedAt,
    required this.lastPausedAt,
    required this.state,
  });
}
