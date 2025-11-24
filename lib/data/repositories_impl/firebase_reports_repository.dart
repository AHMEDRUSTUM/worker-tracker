import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/daily_report.dart';
import '../../domain/repositories/reports_repository.dart';

class FirebaseReportsRepository implements ReportsRepository {
  final FirebaseFirestore _db;
  FirebaseReportsRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('reports');

  int _asIntYmd(dynamic v) {
    if (v is int) return v;
    if (v is String) {
      final p = int.tryParse(v);
      if (p != null) return p;
    }
    return 0;
  }

  int _asIntSeconds(dynamic v) {
    if (v is num) return v.toInt();
    if (v is String) {
      final p = int.tryParse(v);
      if (p != null) return p;
    }
    return 0;
  }

  int _asIntCount(dynamic v) {
    if (v is num) return v.toInt();
    if (v is String) {
      final p = int.tryParse(v);
      if (p != null) return p;
    }
    return 0;
  }

  DailyReport _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};

    // yyyymmdd قد يأتي نصًا أو رقمًا
    final ymd = _asIntYmd(m['yyyymmdd'] ?? m['yyyymmddStr']);

    // قد تجد كلا الحقلين (حسب المصدر): نأخذ الأكبر لضمان الدقّة
    final eff = _asIntSeconds(m['effectiveSeconds']);
    final tot = _asIntSeconds(m['totalSeconds']);
    final seconds = (eff > 0 || tot > 0) ? (eff > tot ? eff : tot) : 0;

    // sessions أو sessionsCount
    final sessions = _asIntCount(m['sessionsCount'] ?? m['sessions']);

    return DailyReport(
      id: d.id,
      workerId: (m['workerId'] as String?) ?? '',
      yyyymmdd: ymd,
      effectiveSeconds: seconds,
      sessionsCount: sessions,
      updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  @override
  Stream<List<DailyReport>> watchReports(ReportsQuery q) {
    // نبقي where بسيطة لتفادي تعارض أنواع yyyymmdd (نفلتر بالتاريخ في العميل)
    Query<Map<String, dynamic>> query = _col;

    if (q.workerId != null && q.workerId!.isNotEmpty) {
      query = query.where('workerId', isEqualTo: q.workerId);
    }

    query = query.orderBy('updatedAt', descending: true).limit(q.limit);

    return query.snapshots().map((snap) {
      final all = snap.docs.map(_fromDoc).toList();

      final filtered =
          all
              .where((r) => r.yyyymmdd >= q.fromYmd && r.yyyymmdd <= q.toYmd)
              .toList();

      filtered.sort((a, b) => b.yyyymmdd.compareTo(a.yyyymmdd));
      return filtered;
    });
  }
}
