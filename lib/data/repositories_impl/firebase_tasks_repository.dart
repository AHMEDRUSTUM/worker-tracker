// lib/data/repositories_impl/firebase_tasks_repository.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/task.dart';
import '../../domain/entities/task_note.dart';
import '../../domain/repositories/tasks_repository.dart';

class FirebaseTasksRepository implements TasksRepository {
  final FirebaseFirestore _db;
  FirebaseTasksRepository(this._db);

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('tasks');

  Task _fromTaskDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    final statusStr = (m['status'] as String?) ?? 'todo';
    final prioStr   = (m['priority'] as String?) ?? 'normal';
    final TaskStatus st = switch (statusStr) {
      'inProgress' => TaskStatus.inProgress,
      'done'       => TaskStatus.done,
      _            => TaskStatus.todo,
    };
    final TaskPriority pr = switch (prioStr) {
      'low'    => TaskPriority.low,
      'high'   => TaskPriority.high,
      _        => TaskPriority.normal,
    };
    return Task(
      id: d.id,
      title: m['title'] as String? ?? '',
      description: m['description'] as String? ?? '',
      assignedTo: m['assignedTo'] as String? ?? '',
      createdBy: m['createdBy'] as String? ?? '',
      siteId: m['siteId'] as String?,
      status: st,
      priority: pr,
      dueDate: (m['dueDate'] as Timestamp?)?.toDate(),
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (m['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> _toCreate({
    required String title,
    required String description,
    required String assignedTo,
    required String createdBy,
    String? siteId,
    TaskPriority priority = TaskPriority.normal,
    DateTime? dueDate,
  }) {
    final pr = switch (priority) {
      TaskPriority.low    => 'low',
      TaskPriority.high   => 'high',
      _                   => 'normal',
    };
    return {
      'title': title,
      'description': description,
      'assignedTo': assignedTo,
      'createdBy': createdBy,
      'siteId': siteId,
      'status': 'todo',
      'priority': pr,
      'dueDate': dueDate == null ? null : Timestamp.fromDate(dueDate),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'notesCount': 0,
    };
  }

  @override
  Stream<List<Task>> watchAllTasksForAdmin({int limit = 200}) {
    return _col.orderBy('updatedAt', descending: true).limit(limit).snapshots()
      .map((qs) => qs.docs.map(_fromTaskDoc).toList());
  }

  @override
  Stream<List<Task>> watchTasksForWorker(String workerId, {int limit = 200}) {
    return _col.where('assignedTo', isEqualTo: workerId)
      .orderBy('updatedAt', descending: true).limit(limit).snapshots()
      .map((qs) => qs.docs.map(_fromTaskDoc).toList());
  }

  @override
  Future<String> createTask({
    required String title,
    required String description,
    required String assignedTo,
    required String createdBy,
    String? siteId,
    TaskPriority priority = TaskPriority.normal,
    DateTime? dueDate,
  }) async {
    final doc = await _col.add(_toCreate(
      title: title,
      description: description,
      assignedTo: assignedTo,
      createdBy: createdBy,
      siteId: siteId,
      priority: priority,
      dueDate: dueDate,
    ));
    return doc.id;
  }

  @override
  Future<void> updateTaskStatus(String taskId, TaskStatus status) async {
    final st = switch (status) {
      TaskStatus.inProgress => 'inProgress',
      TaskStatus.done       => 'done',
      _                     => 'todo',
    };
    await _col.doc(taskId).update({
      'status': st,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // -------------------- Notes --------------------
  CollectionReference<Map<String, dynamic>> _notesCol(String taskId) =>
      _col.doc(taskId).collection('notes');

  TaskNote _fromNoteDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data()!;
    return TaskNote(
      id: d.id,
      taskId: (m['taskId'] as String?) ?? '',
      authorId: (m['authorId'] as String?) ?? '',
      authorRole: (m['authorRole'] as String?) ?? 'worker',
      text: (m['text'] as String?) ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  @override
  Stream<List<TaskNote>> watchNotes(String taskId) {
    return _notesCol(taskId).orderBy('createdAt', descending: false).snapshots()
      .map((qs) => qs.docs.map(_fromNoteDoc).toList());
  }

  @override
  Future<void> addNote({
    required String taskId,
    required String authorId,
    required String authorRole,
    required String text,
  }) async {
    final batch = _db.batch();
    final noteRef = _notesCol(taskId).doc();
    batch.set(noteRef, {
      'taskId': taskId,
      'authorId': authorId,
      'authorRole': authorRole, // 'admin' or 'worker'
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_col.doc(taskId), {
      'notesCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _col.doc(taskId).delete();
  }
}
