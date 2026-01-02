import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/repositories/users_repository.dart';
import '../../data/repositories_impl/firebase_users_repository.dart';

import '../../domain/repositories/sites_repository.dart';
import '../../data/repositories_impl/firebase_sites_repository.dart';

import '../../domain/repositories/workers_repository.dart';
import '../../data/repositories_impl/firebase_workers_repository.dart';

import '../../domain/repositories/sessions_repository.dart';
import '../../data/repositories_impl/firebase_sessions_repository.dart';

final usersRepoProvider = Provider<UsersRepository>((ref) {
  return FirebaseUsersRepository(FirebaseFirestore.instance);
});

final sitesRepoProvider = Provider<SitesRepository>((ref) {
  return FirebaseSitesRepository(FirebaseFirestore.instance);
});

final workersRepoProvider = Provider<WorkersRepository>((ref) {
  return FirebaseWorkersRepository(FirebaseFirestore.instance);
});

final sessionsRepoProvider = Provider<SessionsRepository>((ref) {
  return FirebaseSessionsRepository(FirebaseFirestore.instance);
});
