import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/worker.dart';
import '../../domain/repositories/workers_repository.dart';

class FirebaseWorkersRepository implements WorkersRepository {
  final FirebaseFirestore _db;
  FirebaseWorkersRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('workers');

  Worker _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return Worker(
      id: d.id,
      firstName: m['firstName'] as String? ?? '',
      lastName:  m['lastName'] as String? ?? '',
      jobTitle:  m['jobTitle'] as String? ?? '',
      siteId:    m['siteId'] as String? ?? '',
    );
  }

  Map<String, dynamic> _to(Worker w) => {
        'firstName': w.firstName,
        'lastName':  w.lastName,
        'jobTitle':  w.jobTitle,
        'siteId':    w.siteId,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  @override
  Stream<List<Worker>> watchWorkers() {
    return _col.orderBy('firstName').snapshots()
      .map((qs) => qs.docs.map(_fromDoc).toList());
  }

  @override
  Future<Worker?> getWorker(String id) async {
    final d = await _col.doc(id).get();
    if (!d.exists || d.data() == null) return null;
    return _fromDoc(d);
  }

  @override
  Future<void> assignSite(String workerId, String siteId) async {
    final doc = _col.doc(workerId);
    final snap = await doc.get();

    Future<Map<String, dynamic>> _userFields() async {
      final userSnap = await _db.collection('users').doc(workerId).get();
      final data = userSnap.data() ?? const <String, dynamic>{};
      return {
        'firstName': (data['firstName'] as String?)?.trim() ?? '',
        'lastName': (data['lastName'] as String?)?.trim() ?? '',
        'jobTitle': (data['jobTitle'] as String?)?.trim() ?? '',
      };
    }

    if (!snap.exists) {
      final userFields = await _userFields();
      await doc.set({
        ...userFields,
        'siteId': siteId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    final existing = snap.data() ?? const <String, dynamic>{};
    final needsUserData = ((existing['firstName'] as String?)?.isEmpty ?? true) ||
        ((existing['lastName'] as String?)?.isEmpty ?? true) ||
        ((existing['jobTitle'] as String?)?.isEmpty ?? true);

    final updates = <String, dynamic>{
      'siteId': siteId,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (needsUserData) {
      final userFields = await _userFields();
      updates.addAll(userFields);
    }

    await doc.update(updates);
  }
}
