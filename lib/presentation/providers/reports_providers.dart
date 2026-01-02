import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/daily_report.dart';
import '../../domain/repositories/reports_repository.dart';
import '../../data/repositories_impl/firebase_reports_repository.dart';

final reportsRepoProvider = Provider<ReportsRepository>((ref) {
  return FirebaseReportsRepository(FirebaseFirestore.instance);
});

final adminReportsProvider =
    StreamProvider.family.autoDispose<List<DailyReport>, ReportsQuery>((ref, q) {
  return ref.watch(reportsRepoProvider).watchReports(q);
});
