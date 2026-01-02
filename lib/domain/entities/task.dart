// lib/domain/entities/task.dart
enum TaskStatus { todo, inProgress, done }
enum TaskPriority { low, normal, high }

class Task {
  final String id;
  final String title;
  final String description;
  final String assignedTo;  // workerId (uid)
  final String createdBy;   // admin uid
  final String? siteId;

  final TaskStatus status;
  final TaskPriority priority;

  final DateTime? dueDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final int notesCount;

  const Task({
    required this.id,
    required this.title,
    required this.description,
    required this.assignedTo,
    required this.createdBy,
    this.siteId,
    required this.status,
    required this.priority,
    this.dueDate,
    this.createdAt,
    this.updatedAt,
    this.notesCount = 0,
  });
}
