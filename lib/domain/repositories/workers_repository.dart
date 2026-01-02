import '../entities/worker.dart';

abstract class WorkersRepository {
  Stream<List<Worker>> watchWorkers();
  Future<Worker?> getWorker(String id);
  Future<void> assignSite(String workerId, String siteId); // upsert
}
