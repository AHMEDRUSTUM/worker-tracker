import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/repositories_impl/firebase_presence_repository.dart';
import '../../domain/repositories/presence_repository.dart';
import '../../domain/entities/presence.dart';

/// عدّلها حسب مكان تخزين presence لديك
const bool kPresenceIsTopLevel = true; // أو false إن كانت subcollection

final presenceRepoProvider = Provider<PresenceRepository>((ref) {
  return FirebasePresenceRepository(
    FirebaseFirestore.instance,
    topLevel: kPresenceIsTopLevel,
  );
});

/// نافذة الزمن الافتراضية: آخر 10 دقائق
final presenceStreamProvider =
    StreamProvider.family.autoDispose<List<PresenceDoc>, Duration>((ref, window) {
  return ref.watch(presenceRepoProvider).watchRecent(window: window);
});
