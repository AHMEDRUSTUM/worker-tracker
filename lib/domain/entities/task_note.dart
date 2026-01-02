class TaskNote {
  final String id;
  final String taskId;
  final String authorId;   // uid
  final String authorRole; // 'admin' | 'worker'
  final String text;
  final DateTime createdAt;

  const TaskNote({
    required this.id,
    required this.taskId,
    required this.authorId,
    required this.authorRole,
    required this.text,
    required this.createdAt,
  });
}
