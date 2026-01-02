import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/daily_report.dart';
import '../../domain/repositories/reports_repository.dart';

class FirebaseReportsRepository implements ReportsRepository {
  final FirebaseFirestore _db;
  FirebaseReportsRepository(this._db);

  // 1. الاسم الصحيح للمجموعة (كما في الصورة السابقة)
  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('daily_reports');

  // --- دوال مساعدة لتحويل البيانات بأمان ---
  int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  DailyReport _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    
    return DailyReport(
      id: d.id,
      workerId: (m['workerId'] as String?) ?? '',
      yyyymmdd: _asInt(m['yyyymmdd']),
      effectiveSeconds: _asInt(m['effectiveSeconds']),
      sessionsCount: _asInt(m['sessionsCount']),
      updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // ✅ 2. تنفيذ الدالة المطلوبة watchReports (Stream)
  @override
  Stream<List<DailyReport>> watchReports(ReportsQuery q) {
    try {
      Query<Map<String, dynamic>> query = _col;

      // أ. فلترة حسب العامل
      if (q.workerId != null && q.workerId!.isNotEmpty) {
        query = query.where('workerId', isEqualTo: q.workerId);
      }

      // ب. فلترة حسب التاريخ (من وإلى)
      // هذا يضمن جلب البيانات المطلوبة فقط
      query = query
          .where('yyyymmdd', isGreaterThanOrEqualTo: q.fromYmd)
          .where('yyyymmdd', isLessThanOrEqualTo: q.toYmd);

      // ج. الترتيب (الأحدث أولاً)
      query = query.orderBy('yyyymmdd', descending: true);

      // د. إرجاع Stream
      return query.snapshots().map((snapshot) {
        return snapshot.docs.map(_fromDoc).toList();
      });
      
    } catch (e) {
      print("********************************************************Error watching reports: $e");
      // في حالة حدوث خطأ، نرجع قائمة فارغة أو نرمي الخطأ
      return Stream.error(e);
    }
  }
}