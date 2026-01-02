import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/presence.dart';
import '../../domain/repositories/presence_repository.dart';

class FirebasePresenceRepository implements PresenceRepository {
  final FirebaseFirestore _db;
  final bool topLevel; // true => /presence/{uid} ، false => /workers/{uid}/presence/current

  FirebasePresenceRepository(this._db, {this.topLevel = true});

  @override
  Stream<List<PresenceDoc>> watchRecent({
    Duration window = const Duration(minutes: 10),
  }) {
    final since = Timestamp.fromDate(DateTime.now().subtract(window));

    final Query<Map<String, dynamic>> q = topLevel
        ? _db
            .collection('presence')
            .where('lastSeenAt', isGreaterThan: since)
            .orderBy('lastSeenAt', descending: true)
            .limit(500)
        : _db
            .collectionGroup('presence')
            .where('lastSeenAt', isGreaterThan: since)
            .orderBy('lastSeenAt', descending: true)
            .limit(500);

    return q.snapshots().map(
          (snap) => snap.docs
              .map((d) => PresenceDoc.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  @override
  Future<void> upsert({
    required String workerId,
    required double lat,
    required double lng,
    String? status,
    String? sessionId,
    DateTime? at,
  }) async {
    final data = <String, Object?>{
      'workerId': workerId,
      'lat': lat,
      'lng': lng,
      if (status != null) 'status': status,
      if (sessionId != null) 'sessionId': sessionId,
      'lastSeenAt':
          at != null ? Timestamp.fromDate(at) : FieldValue.serverTimestamp(),
    };

    if (topLevel) {
      // /presence/{uid}
      await _db
          .collection('presence')
          .doc(workerId)
          .set(data, SetOptions(merge: true));
    } else {
      // /workers/{uid}/presence/current
      await _db
          .collection('workers')
          .doc(workerId)
          .collection('presence')
          .doc('current')
          .set(data, SetOptions(merge: true));
    }
  }
}
