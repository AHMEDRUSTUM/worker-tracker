import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/worker.dart';
import '../../domain/entities/user_doc.dart';
import '../../domain/entities/session.dart';
import '../providers/repository_providers.dart';

/// المواقع (الأساسي)
final sitesStreamProvider = StreamProvider<List<Site>>((ref) {
  return ref.watch(sitesRepoProvider).watchSites();
});

/// كلّ وثائق workers (الأساسي)
final workersStreamProvider = StreamProvider<List<Worker>>((ref) {
  return ref.watch(workersRepoProvider).watchWorkers();
});

/// المستخدمون الذين role=worker و status=approved
final approvedWorkersUsersProvider = StreamProvider<List<UserDoc>>((ref) {
  return ref.watch(usersRepoProvider).watchApprovedWorkers();
});

/// جلسات عامل معيّن
final sessionsByWorkerProvider =
    StreamProvider.family<List<Session>, String>((ref, workerId) {
  return ref.watch(sessionsRepoProvider).watchSessionsByWorker(workerId);
});

/// --------- مزوّدات alias للتوافق مع الصفحات القديمة ---------

/// الطلبات المعلّقة
final pendingUsersProvider = StreamProvider<List<UserDoc>>((ref) {
  return ref.watch(usersRepoProvider).watchPendingUsers();
});

/// المواقع (Alias)
final sitesProvider = StreamProvider<List<Site>>((ref) {
  return ref.watch(sitesRepoProvider).watchSites();
});

/// العمال (Alias)
final workersProvider = StreamProvider<List<Worker>>((ref) {
  return ref.watch(workersRepoProvider).watchWorkers();
});
