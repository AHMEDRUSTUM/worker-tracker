import '../entities/presence.dart';

abstract class PresenceRepository {
  /// بثّ آخر مواقع العمال ضمن نافذة زمنية (افتراضي 10 دقائق).
  Stream<List<PresenceDoc>> watchRecent({
    Duration window = const Duration(minutes: 10),
  });

  /// إنشاء/تحديث موقع العامل الحالي.
  /// [status] و [sessionId] حقول اختيارية تُرسلها شاشة العامل لو وُجدت.
  Future<void> upsert({
    required String workerId,
    required double lat,
    required double lng,
    String? status,
    String? sessionId,
    DateTime? at, // إن لم تُمرَّر: نستخدم serverTimestamp
  });
}
