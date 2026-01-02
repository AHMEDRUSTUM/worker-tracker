import 'package:cloud_firestore/cloud_firestore.dart';

class PresenceDoc {
  final String id;         // = workerId (عند التخزين top-level)
  final String workerId;
  final double lat;
  final double lng;
  final DateTime? lastSeenAt;
  final String? status;    // running / paused / idle ... (اختياري)
  final String? sessionId; // إن وُجدت جلسة حالية

  const PresenceDoc({
    required this.id,
    required this.workerId,
    required this.lat,
    required this.lng,
    required this.lastSeenAt,
    this.status,
    this.sessionId,
  });

  factory PresenceDoc.fromMap(Map<String, dynamic> m, String id) {
    final ts = m['lastSeenAt'];
    DateTime? at;
    if (ts is Timestamp) {
      at = ts.toDate();
    } else if (ts is String) {
      at = DateTime.tryParse(ts);
    }
    return PresenceDoc(
      id: id,
      workerId: (m['workerId'] as String?) ?? id,
      lat: (m['lat'] as num?)?.toDouble() ?? 0,
      lng: (m['lng'] as num?)?.toDouble() ?? 0,
      lastSeenAt: at,
      status: m['status'] as String?,
      sessionId: m['sessionId'] as String?,
    );
  }
}
