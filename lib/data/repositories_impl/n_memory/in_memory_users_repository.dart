import 'dart:async';
import '../../../domain/entities/user_doc.dart';
import '../../../domain/repositories/users_repository.dart';

class InMemoryUsersRepository implements UsersRepository {
  final _users = <String, UserDoc>{};
  final _pendingCtrl = StreamController<List<UserDoc>>.broadcast();

  InMemoryUsersRepository() {
    // بيانات مبدئية للتجربة
    final admin = const UserDoc(
      uid: 'admin-1',
      email: 'admin@example.com',
      role: 'admin',
      status: 'approved',
      workerId: null,
    );
    final userPending = const UserDoc(
      uid: 'user-1',
      email: 'user1@example.com',
      role: 'user',
      status: 'pending',
      workerId: 'worker-1',
    );
    final userApproved = const UserDoc(
      uid: 'user-2',
      email: 'user2@example.com',
      role: 'user',
      status: 'approved',
      workerId: 'worker-2',
    );

    _users[admin.uid] = admin;
    _users[userPending.uid] = userPending;
    _users[userApproved.uid] = userApproved;

    _emit();
  }

  void _emit() {
    final pend = _users.values
        .where((u) => u.status == 'pending')
        .toList(growable: false);
    _pendingCtrl.add(pend);
  }

  @override
  Stream<List<UserDoc>> watchPendingUsers() async* {
    // لقطة أولية دائمًا
    yield _users.values
        .where((u) => u.status == 'pending')
        .toList(growable: false);
    // ثم البث الحي
    yield* _pendingCtrl.stream;
  }

  @override
  Future<UserDoc?> getUser(String uid) async => _users[uid];

  @override
  Future<void> upsertUser(UserDoc user) async {
    _users[user.uid] = user;
    _emit();
  }

  @override
  Future<void> approveUser(String uid) async {
    final u = _users[uid];
    if (u == null) return;
    _users[uid] = u.copyWith(status: 'approved');
    _emit();
  }

  @override
  Future<void> rejectUser(String uid) async {
    final u = _users[uid];
    if (u == null) return;
    _users[uid] = u.copyWith(status: 'rejected');
    _emit();
  }
}
