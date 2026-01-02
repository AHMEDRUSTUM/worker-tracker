import '../entities/session.dart';

abstract class SessionsRepository {
  Stream<List<Session>> watchSessionsByWorker(String workerId);

  Future<String> startSession({
    required String workerId,
    required String siteId,
    required DateTime startedAt,
  });

  Future<void> pauseOutside({
    required String sessionId,
    required DateTime pausedAt,
  });

  Future<void> resumeSession({
    required String sessionId,
    required DateTime resumedAt,
  });

  Future<void> endSession({
    required String sessionId,
    required DateTime endedAt,
    required int effectiveSeconds,
  });
}
