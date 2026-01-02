import 'dart:async';
import '../../../domain/entities/session.dart';
import '../../../domain/entities/tick.dart';
import '../../../domain/repositories/sessions_repository.dart';
import 'id_gen.dart';

class InMemorySessionsRepository implements SessionsRepository {
  final _sessions = <String, Session>{}; // key = sessionId
  final _sessionsByWorker = <String, List<String>>{}; // workerId -> [sessionIds]
  final _ticksBySession = <String, List<Tick>>{}; // sessionId -> ticks

  final _sessionsCtrlByWorker = <String, StreamController<List<Session>>>{};
  final _ticksCtrlBySession = <String, StreamController<List<Tick>>>{};

  void _emitSessions(String workerId) {
    final ids = _sessionsByWorker[workerId] ?? const [];
    final list = ids.map((id) => _sessions[id]!).toList()..sort((a,b)=>b.startAt.compareTo(a.startAt));
    _sessionsCtrlByWorker.putIfAbsent(workerId, () => StreamController<List<Session>>.broadcast()).add(list);
  }

  void _emitTicks(String sessionId) {
    final list = List<Tick>.from(_ticksBySession[sessionId] ?? const [])..sort((a,b)=>a.at.compareTo(b.at));
    _ticksCtrlBySession.putIfAbsent(sessionId, () => StreamController<List<Tick>>.broadcast()).add(list);
  }

  @override
  Stream<List<Session>> watchSessionsByWorker(String workerId) {
    final ctrl = _sessionsCtrlByWorker.putIfAbsent(workerId, () => StreamController<List<Session>>.broadcast());
    // push initial
    Future.microtask(() => _emitSessions(workerId));
    return ctrl.stream;
  }

  @override
  Future<String> startSession({required String workerId, required String siteId, required DateTime startAt}) async {
    final id = IdGen.make('sess');
    final s = Session(
      id: id,
      workerId: workerId,
      siteId: siteId,
      startAt: startAt,
      status: SessionStatus.running,
      effectiveSeconds: 0,
      lastInsideAt: startAt,
    );
    _sessions[id] = s;
    _sessionsByWorker.putIfAbsent(workerId, () => <String>[]).insert(0, id);
    _emitSessions(workerId);
    return id;
  }

  @override
  Future<void> endSession({required String workerId, required String sessionId, required DateTime endAt}) async {
    final s = _sessions[sessionId];
    if (s == null) return;
    _sessions[sessionId] = s.copyWith(endAt: endAt, status: SessionStatus.ended);
    _emitSessions(workerId);
  }

  @override
  Future<void> pauseSession({required String workerId, required String sessionId, required DateTime at}) async {
    final s = _sessions[sessionId];
    if (s == null) return;
    _sessions[sessionId] = s.copyWith(status: SessionStatus.paused);
    _emitSessions(workerId);
  }

  @override
  Future<void> resumeSession({required String workerId, required String sessionId, required DateTime at}) async {
    final s = _sessions[sessionId];
    if (s == null) return;
    _sessions[sessionId] = s.copyWith(status: SessionStatus.running, lastInsideAt: at);
    _emitSessions(workerId);
  }

  @override
  Future<void> addEffectiveSeconds({required String workerId, required String sessionId, required int seconds}) async {
    final s = _sessions[sessionId];
    if (s == null) return;
    _sessions[sessionId] = s.copyWith(effectiveSeconds: s.effectiveSeconds + seconds);
    _emitSessions(workerId);
  }

  @override
  Stream<List<Tick>> watchTicks(String workerId, String sessionId) {
    final ctrl = _ticksCtrlBySession.putIfAbsent(sessionId, () => StreamController<List<Tick>>.broadcast());
    Future.microtask(() => _emitTicks(sessionId));
    return ctrl.stream;
  }

  @override
  Future<String> addTick({
    required String workerId,
    required String sessionId,
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    required DateTime at,
    required bool inside,
  }) async {
    final id = IdGen.make('tick');
    final t = Tick(
      id: id,
      sessionId: sessionId,
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      speed: speed,
      at: at,
      inside: inside,
    );
    _ticksBySession.putIfAbsent(sessionId, () => <Tick>[]);
    _ticksBySession[sessionId]!.add(t);
    _emitTicks(sessionId);
    return id;
  }
}
