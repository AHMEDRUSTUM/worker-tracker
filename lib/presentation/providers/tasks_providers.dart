import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_note.dart'; // تأكد أن هذا الملف موجود

import '../../domain/repositories/tasks_repository.dart';
import '../../data/repositories_impl/firebase_tasks_repository.dart';

/// المستودع نفسه لا يحتاج لـ autoDispose لأنه غالباً Stateless
final tasksRepoProvider = Provider<TasksRepository>((ref) {
  return FirebaseTasksRepository(FirebaseFirestore.instance);
});

/// مهام الأدمن - autoDispose
final adminTasksProvider = StreamProvider.autoDispose<List<Task>>((ref) {
  // تأكد أن دالة watchAllTasksForAdmin موجودة في المستودع
  // أو استخدم watchAllTasks() حسب تسميتك في الملفات السابقة
  return ref.watch(tasksRepoProvider).watchAllTasksForAdmin();
});

/// مهام العامل - autoDispose
final workerTasksProvider =
    StreamProvider.family.autoDispose<List<Task>, String>((ref, workerId) {
  return ref.watch(tasksRepoProvider).watchTasksForWorker(workerId);
});

/// ملاحظات المهمة - autoDispose
final taskNotesProvider =
    StreamProvider.family.autoDispose<List<TaskNote>, String>((ref, taskId) {
  return ref.watch(tasksRepoProvider).watchNotes(taskId);
});