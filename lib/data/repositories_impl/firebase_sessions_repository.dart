// lib/data/repositories_impl/firebase_sessions_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/session.dart';
import '../../domain/repositories/sessions_repository.dart';

class FirebaseSessionsRepository implements SessionsRepository {
  final FirebaseFirestore _db;
  FirebaseSessionsRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('sessions');

  Session _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final stStr = (m['state'] as String?) ?? 'running';
    final st = switch (stStr) {
      'paused' => SessionState.paused,
      'ended' => SessionState.ended,
      _ => SessionState.running,
    };
    return Session(
      id: d.id,
      workerId: m['workerId'] as String? ?? '',
      siteId: m['siteId'] as String? ?? '',
      startedAt: (m['startedAt'] as Timestamp).toDate(),
      endedAt: (m['endedAt'] as Timestamp?)?.toDate(),
      effectiveSeconds: (m['effectiveSeconds'] as num?)?.toInt() ?? 0,
      lastResumedAt: (m['lastResumedAt'] as Timestamp?)?.toDate(),
      lastPausedAt: (m['lastPausedAt'] as Timestamp?)?.toDate(),
      state: st,
    );
  }

  @override
  Stream<List<Session>> watchSessionsByWorker(String workerId) {
    return _col
        .where('workerId', isEqualTo: workerId)
        // ملاحظة: أزلنا orderBy لتجنّب الفهرس المركّب الآن
        .snapshots()
        .map((qs) => qs.docs.map(_fromDoc).toList());
  }

  @override
  Future<String> startSession({
    required String workerId,
    required String siteId,
    required DateTime startedAt,
  }) async {
    final doc = await _col.add({
      'workerId': workerId,
      'siteId': siteId,
      'startedAt': Timestamp.fromDate(startedAt),
      'endedAt': null,
      'effectiveSeconds': 0,
      'state': 'running',
      'lastResumedAt': Timestamp.fromDate(startedAt),
      'lastPausedAt': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Future<void> pauseOutside({
    required String sessionId,
    required DateTime pausedAt,
  }) async {
    final doc = _col.doc(sessionId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) return;

      final m = snap.data() as Map<String, dynamic>;
      final state = (m['state'] as String?) ?? 'running';
      final lastResumedAt = (m['lastResumedAt'] as Timestamp?)?.toDate();
      final eff = (m['effectiveSeconds'] as num?)?.toInt() ?? 0;

      int newEff = eff;
      if (state == 'running' && lastResumedAt != null) {
        final delta = pausedAt.difference(lastResumedAt).inSeconds;
        if (delta > 0) newEff += delta;
      }

      tx.update(doc, {
        'state': 'paused',
        'effectiveSeconds': newEff,
        'lastPausedAt': Timestamp.fromDate(pausedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> resumeSession({
    required String sessionId,
    required DateTime resumedAt,
  }) async {
    await _col.doc(sessionId).update({
      'state': 'running',
      'lastResumedAt': Timestamp.fromDate(resumedAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> endSession({
    required String sessionId,
    required DateTime endedAt,
    required int
    effectiveSeconds, // يُستعمل كحدّ أعلى إن أرسلت رقمًا أكبر (للأمان)
  }) async {
    final doc = _col.doc(sessionId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(doc);
      if (!snap.exists) return;

      final m = snap.data() as Map<String, dynamic>;
      final state = (m['state'] as String?) ?? 'running';
      final lastResumedAt = (m['lastResumedAt'] as Timestamp?)?.toDate();
      final eff = (m['effectiveSeconds'] as num?)?.toInt() ?? 0;

      int newEff = eff;
      if (state == 'running' && lastResumedAt != null) {
        final delta = endedAt.difference(lastResumedAt).inSeconds;
        if (delta > 0) newEff += delta;
      }
      if (effectiveSeconds > newEff) newEff = effectiveSeconds;

      tx.update(doc, {
        'state': 'ended',
        'endedAt': Timestamp.fromDate(endedAt),
        'effectiveSeconds': newEff,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
