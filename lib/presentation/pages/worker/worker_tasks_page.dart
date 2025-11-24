import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/fake_auth_provider.dart';
import '../../providers/tasks_providers.dart';
import '../../../domain/entities/task.dart';

class WorkerTasksPage extends ConsumerWidget {
  const WorkerTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authControllerProvider);
    final workerId = me?.workerId ?? me?.uid ?? 'unknown';
    final tasks = ref.watch(workerTasksProvider(workerId));
    final repo = ref.watch(tasksRepoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('مهامي')),
      body: tasks.when(
        data:
            (list) =>
                list.isEmpty
                    ? const Center(child: Text('لا توجد مهام مسندة'))
                    : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final t = list[i];
                        return ListTile(
                          leading: _statusIcon(t.status),
                          title: Text(t.title),
                          subtitle: Text(_statusLabel(t.status)),
                          trailing: PopupMenuButton<TaskStatus>(
                            onSelected: (s) => repo.updateTaskStatus(t.id, s),
                            itemBuilder:
                                (_) => const [
                                  PopupMenuItem(
                                    value: TaskStatus.todo,
                                    child: Text('جديد'),
                                  ),
                                  PopupMenuItem(
                                    value: TaskStatus.inProgress,
                                    child: Text('قيد التنفيذ'),
                                  ),
                                  PopupMenuItem(
                                    value: TaskStatus.done,
                                    child: Text('منتهٍ'),
                                  ),
                                ],
                            child: const Icon(Icons.swap_horiz),
                          ),
                          onTap:
                              () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _WorkerTaskDetail(task: t),
                                ),
                              ),
                        );
                      },
                    ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
      ),
    );
  }

  Widget _statusIcon(TaskStatus s) => Icon(switch (s) {
    TaskStatus.todo => Icons.circle_outlined,
    TaskStatus.inProgress => Icons.timelapse,
    TaskStatus.done => Icons.check_circle_outline,
  });

  String _statusLabel(TaskStatus s) => switch (s) {
    TaskStatus.todo => 'جديد',
    TaskStatus.inProgress => 'قيد التنفيذ',
    TaskStatus.done => 'منتهٍ',
  };
}

class _WorkerTaskDetail extends ConsumerWidget {
  final Task task;
  const _WorkerTaskDetail({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(taskNotesProvider(task.id));
    final me = ref.watch(authControllerProvider);
    final repo = ref.watch(tasksRepoProvider);

    return Scaffold(
      appBar: AppBar(title: Text(task.title)),
      body: Column(
        children: [
          ListTile(
            title: Text(task.description.isEmpty ? 'لا وصف' : task.description),
            subtitle: Text('الحالة: ${task.status.name}'),
          ),
          const Divider(height: 1),
          Expanded(
            child: notes.when(
              data:
                  (list) =>
                      list.isEmpty
                          ? const Center(child: Text('لا توجد ملاحظات'))
                          : ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (_, i) {
                              final n = list[i];
                              return ListTile(
                                leading: Icon(
                                  n.authorRole == 'admin'
                                      ? Icons.verified_user
                                      : Icons.badge,
                                ),
                                title: Text(n.text),
                                subtitle: Text(
                                  '${n.authorRole} • ${n.authorId}',
                                ),
                              );
                            },
                          ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
            ),
          ),
          _AddNoteBar(taskId: task.id),
        ],
      ),
    );
  }
}

class _AddNoteBar extends ConsumerStatefulWidget {
  final String taskId;
  const _AddNoteBar({required this.taskId});

  @override
  ConsumerState<_AddNoteBar> createState() => _AddNoteBarState();
}

class _AddNoteBarState extends ConsumerState<_AddNoteBar> {
  final _c = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider);
    return SafeArea(
      top: false,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _c,
              decoration: const InputDecoration(
                hintText: 'اكتب ملاحظة للأدمن...',
                contentPadding: EdgeInsets.all(12),
              ),
              onChanged: (_) => setState(() {}), // 👈 مهم لتفعيل زر الإرسال
            ),
          ),
          IconButton(
            onPressed:
                _busy || _c.text.trim().isEmpty
                    ? null
                    : () async {
                      setState(() => _busy = true);
                      await ref
                          .read(tasksRepoProvider)
                          .addNote(
                            taskId: widget.taskId,
                            authorId: me?.uid ?? 'unknown',
                            authorRole: 'worker',
                            text: _c.text.trim(),
                          );
                      _c.clear();
                      setState(() => _busy = false);
                    },
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
