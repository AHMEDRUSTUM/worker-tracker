import '../entities/user_doc.dart';

abstract class UsersRepository {
  Future<UserDoc?> getUser(String uid);

  /// عمّال موافَق عليهم (role=worker && status=approved)
  Stream<List<UserDoc>> watchApprovedWorkers();

  /// المستخدمون ذوو الحالة pending
  Stream<List<UserDoc>> watchPendingUsers();

  /// موافقة مستخدم
  Future<void> approveUser(String uid);

  /// رفض مستخدم
  Future<void> rejectUser(String uid);

  /// إنشاء وثيقة مستخدم بالحالة pending (يُستدعى عند التسجيل لأول مرة)
  Future<void> createPendingUser({
    required String uid,
    required String email,
    required String firstName,
    required String lastName,
    required String jobTitle,
  });
}
