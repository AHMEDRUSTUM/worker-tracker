// lib/presentation/providers/tasks_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_note.dart';

import '../../domain/repositories/tasks_repository.dart';
import '../../data/repositories_impl/firebase_tasks_repository.dart';

final tasksRepoProvider = Provider<TasksRepository>((ref) {
  return FirebaseTasksRepository(FirebaseFirestore.instance);
});

final adminTasksProvider = StreamProvider.autoDispose<List<Task>>((ref) {
  return ref.watch(tasksRepoProvider).watchAllTasksForAdmin();
});

final workerTasksProvider =
    StreamProvider.family.autoDispose<List<Task>, String>((ref, workerId) {
  return ref.watch(tasksRepoProvider).watchTasksForWorker(workerId);
});

final taskNotesProvider =
    StreamProvider.family.autoDispose<List<TaskNote>, String>((ref, taskId) {
  return ref.watch(tasksRepoProvider).watchNotes(taskId);
});
