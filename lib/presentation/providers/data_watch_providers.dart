import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/worker.dart';
import '../../domain/entities/user_doc.dart';
import '../../domain/entities/session.dart';
import '../providers/repository_providers.dart';

/// المواقع (الأساسي) - autoDispose لإلغاء الاشتراك عند عدم الحاجة
final sitesStreamProvider = StreamProvider.autoDispose<List<Site>>((ref) {
  return ref.watch(sitesRepoProvider).watchSites();
});

/// كلّ وثائق workers (الأساسي)
final workersStreamProvider = StreamProvider.autoDispose<List<Worker>>((ref) {
  return ref.watch(workersRepoProvider).watchWorkers();
});

/// المستخدمون الذين role=worker و status=approved
final approvedWorkersUsersProvider = StreamProvider.autoDispose<List<UserDoc>>((ref) {
  return ref.watch(usersRepoProvider).watchApprovedWorkers();
});

/// جلسات عامل معيّن
final sessionsByWorkerProvider =
    StreamProvider.family.autoDispose<List<Session>, String>((ref, workerId) {
  return ref.watch(sessionsRepoProvider).watchSessionsByWorker(workerId);
});

/// --------- مزوّدات alias للتوافق مع الصفحات القديمة ---------

/// الطلبات المعلّقة
final pendingUsersProvider = StreamProvider.autoDispose<List<UserDoc>>((ref) {
  return ref.watch(usersRepoProvider).watchPendingUsers();
});

/// المواقع (Alias)
final sitesProvider = StreamProvider.autoDispose<List<Site>>((ref) {
  return ref.watch(sitesRepoProvider).watchSites();
});

/// العمال (Alias)
final workersProvider = StreamProvider.autoDispose<List<Worker>>((ref) {
  return ref.watch(workersRepoProvider).watchWorkers();
});

/// مزود الحضور المباشر (Presence)
final presenceStreamProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('presence')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
});