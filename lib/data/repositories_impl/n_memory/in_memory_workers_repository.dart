import 'dart:async';
import '../../../domain/entities/worker.dart';
import '../../../domain/repositories/workers_repository.dart';
import 'id_gen.dart';

class InMemoryWorkersRepository implements WorkersRepository {
  final _workers = <String, Worker>{};
  final _ctrl = StreamController<List<Worker>>.broadcast();

  InMemoryWorkersRepository() {
    final w1 = Worker(
      id: 'worker-1',
      userId: 'user-1',
      firstName: 'أحمد',
      lastName: 'علي',
      jobTitle: 'فني',
      siteId: 'site-1',
    );
    final w2 = Worker(
      id: 'worker-2',
      userId: 'user-2',
      firstName: 'سعيد',
      lastName: 'مراد',
      jobTitle: 'سائق',
      siteId: 'site-2',
    );
    _workers[w1.id] = w1;
    _workers[w2.id] = w2;
    _emit();
  }

  void _emit() {
    _ctrl.add(_workers.values.toList(growable: false));
  }

  @override
  Stream<List<Worker>> watchWorkers() async* {
    // لقطة أولية
    yield _workers.values.toList(growable: false);
    // ثم البث
    yield* _ctrl.stream;
  }

  @override
  Future<Worker?> getWorker(String id) async => _workers[id];

  @override
  Future<String> createWorker(Worker worker) async {
    final id = (worker.id.isEmpty) ? IdGen.make('worker') : worker.id;
    _workers[id] = Worker(
      id: id,
      userId: worker.userId,
      firstName: worker.firstName,
      lastName: worker.lastName,
      jobTitle: worker.jobTitle,
      siteId: worker.siteId,
      lastAt: worker.lastAt,
      lastLat: worker.lastLat,
      lastLng: worker.lastLng,
      lastAccuracy: worker.lastAccuracy,
    );
    _emit();
    return id;
  }

  @override
  Future<void> updateWorker(Worker worker) async {
    if (!_workers.containsKey(worker.id)) return;
    _workers[worker.id] = worker;
    _emit();
  }

  @override
  Future<void> assignSite(String workerId, String siteId) async {
    final w = _workers[workerId];
    if (w == null) return;
    _workers[workerId] = w.copyWith(siteId: siteId);
    _emit();
  }
}
