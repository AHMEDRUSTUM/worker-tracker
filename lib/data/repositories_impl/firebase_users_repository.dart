import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_doc.dart';
import '../../domain/repositories/users_repository.dart';

class FirebaseUsersRepository implements UsersRepository {
  final FirebaseFirestore _db;
  FirebaseUsersRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users');

  UserDoc _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return UserDoc(
      uid: d.id,
      email: m['email'] as String? ?? '',
      firstName: m['firstName'] as String? ?? '',
      lastName: m['lastName'] as String? ?? '',
      jobTitle: m['jobTitle'] as String? ?? '',
      role: (m['role'] as String? ?? 'worker') == 'admin'
          ? UserRole.admin
          : UserRole.worker,
      status: switch (m['status']) {
        'approved' => UserStatus.approved,
        'rejected' => UserStatus.rejected,
        _ => UserStatus.pending,
      },
      workerId: m['workerId'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> _to(UserDoc u) => {
        'email': u.email,
        'firstName': u.firstName,
        'lastName': u.lastName,
        'jobTitle': u.jobTitle,
        'role': u.role == UserRole.admin ? 'admin' : 'worker',
        'status': switch (u.status) {
          UserStatus.approved => 'approved',
          UserStatus.rejected => 'rejected',
          _ => 'pending',
        },
        'workerId': u.workerId,
        'createdAt': FieldValue.serverTimestamp(),
      };

  @override
  Future<UserDoc?> getUser(String uid) async {
    final d = await _col.doc(uid).get();
    if (!d.exists || d.data() == null) return null;
    return _fromDoc(d);
  }

  @override
  Stream<List<UserDoc>> watchApprovedWorkers() {
    return _col
        .where('role', isEqualTo: 'worker')
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((qs) => qs.docs.map(_fromDoc).toList());
  }

  @override
  Stream<List<UserDoc>> watchPendingUsers() {
    return _col
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((qs) => qs.docs.map(_fromDoc).toList());
  }

  @override
  Future<void> approveUser(String uid) async {
    await _col.doc(uid).update({'status': 'approved'});
  }

  @override
  Future<void> rejectUser(String uid) async {
    await _col.doc(uid).update({'status': 'rejected'});
  }

  @override
  Future<void> createPendingUser({
    required String uid,
    required String email,
    required String firstName,
    required String lastName,
    required String jobTitle,
  }) async {
    final u = UserDoc(
      uid: uid,
      email: email,
      firstName: firstName,
      lastName: lastName,
      jobTitle: jobTitle,
      role: UserRole.worker,
      status: UserStatus.pending,
      workerId: null,
      createdAt: DateTime.now(),
    );
    await _col.doc(uid).set(_to(u), SetOptions(merge: true));
  }
}
