import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/site.dart';
import '../../domain/repositories/sessions_repository.dart';
import 'repository_providers.dart';

class TrackingState {
  final String? sessionId;
  final bool running;      // تُحسب
  final bool paused;       // موقوفة
  final DateTime? lastResumedAt; // نقطة الاستئناف (للمؤقّت الحي)
  final String? lastError;

  const TrackingState({
    required this.sessionId,
    required this.running,
    required this.paused,
    this.lastResumedAt,
    this.lastError,
  });

  TrackingState copyWith({
    String? sessionId,
    bool? running,
    bool? paused,
    DateTime? lastResumedAt,
    String? lastError,
  }) =>
      TrackingState(
        sessionId: sessionId ?? this.sessionId,
        running: running ?? this.running,
        paused: paused ?? this.paused,
        lastResumedAt: lastResumedAt,
        lastError: lastError,
      );

  static const idle =
      TrackingState(sessionId: null, running: false, paused: false, lastResumedAt: null);
}

class TrackingArgs {
  final String workerId; // = uid
  final Site site;
  final Duration grace; // مهلة السماح
  TrackingArgs({
    required this.workerId,
    required this.site,
    this.grace = const Duration(minutes: 3),
  });
}

final trackingControllerProvider = StateNotifierProvider.family<TrackingController, TrackingState, TrackingArgs>(
  (ref, args) {
    final repo = ref.read(sessionsRepoProvider);
    return TrackingController(repo, args);
  },
);

class TrackingController extends StateNotifier<TrackingState> {
  final SessionsRepository repo;
  final TrackingArgs args;
  Timer? _graceTimer;

  TrackingController(this.repo, this.args) : super(TrackingState.idle);

  Future<void> start() async {
    try {
      final now = DateTime.now();
      final id = await repo.startSession(
        workerId: args.workerId,
        siteId: args.site.id,
        startedAt: now,
      );
      state = TrackingState(
        sessionId: id,
        running: true,
        paused: false,
        lastResumedAt: now, // يفعّل المؤقّت فورًا
      );
    } catch (e) {
      state = state.copyWith(lastError: 'فشل بدء الجلسة: $e');
    }
  }

  // خرجت من السياج: ابدأ مهلة السماح (إن لم تكن بدأت)
  void onOutsideFencePing() {
    if (state.sessionId == null || state.paused) return;
    if (_graceTimer != null) return; // مهلة تعمل أصلاً

    _graceTimer = Timer(args.grace, () async {
      try {
        await repo.pauseOutside(sessionId: state.sessionId!, pausedAt: DateTime.now());
        state = state.copyWith(running: false, paused: true, lastResumedAt: null);
      } catch (e) {
        state = state.copyWith(lastError: 'فشل الإيقاف المؤقّت: $e');
      } finally {
        _graceTimer?.cancel();
        _graceTimer = null;
      }
    });
  }

  // رجعت للداخل: لو مهلة تعمل نلغيها، وإن كانت متوقفة نستأنف
  Future<void> resumeIfPaused() async {
    if (_graceTimer != null) {
      _graceTimer!.cancel();
      _graceTimer = null;
      // كنّا ما زلنا "running"؛ لا حاجة لتحديث Firestore.
      return;
    }
    if (state.sessionId == null || !state.paused) return;
    try {
      final now = DateTime.now();
      await repo.resumeSession(sessionId: state.sessionId!, resumedAt: now);
      state = state.copyWith(running: true, paused: false, lastResumedAt: now);
    } catch (e) {
      state = state.copyWith(lastError: 'فشل الاستئناف: $e');
    }
  }

  /// إلغاء مؤقّت مهلة السماح بدون استئناف
  void cancelGraceIfAny() {
    _graceTimer?.cancel();
    _graceTimer = null;
  }

  Future<void> end() async {
    try {
      if (state.sessionId != null) {
        await repo.endSession(
          sessionId: state.sessionId!,
          endedAt: DateTime.now(),
          effectiveSeconds: 0,
        );
      }
    } catch (e) {
      state = state.copyWith(lastError: 'فشل الإنهاء: $e');
    } finally {
      _graceTimer?.cancel();
      _graceTimer = null;
      state = TrackingState.idle;
    }
  }

  @override
  void dispose() {
    _graceTimer?.cancel();
    super.dispose();
  }
}

