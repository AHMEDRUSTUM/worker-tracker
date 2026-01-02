// lib/domain/repositories/tasks_repository.dart
import '../entities/task.dart';
import '../entities/task_note.dart';

abstract class TasksRepository {
  // ADMIN
  Stream<List<Task>> watchAllTasksForAdmin({int limit});
  // WORKER
  Stream<List<Task>> watchTasksForWorker(String workerId, {int limit});

  Future<String> createTask({
    required String title,
    required String description,
    required String assignedTo, // workerId (uid)
    required String createdBy,  // admin uid
    String? siteId,
    TaskPriority priority,
    DateTime? dueDate,
  });

  Future<void> updateTaskStatus(String taskId, TaskStatus status);

  // Notes
  Stream<List<TaskNote>> watchNotes(String taskId);
  Future<void> addNote({
    required String taskId,
    required String authorId,
    required String authorRole, // 'admin' | 'worker'
    required String text,
  });

  Future<void> deleteTask(String taskId);
}
