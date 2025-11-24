// lib/presentation/pages/admin/tasks/admin_tasks_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/tasks_providers.dart';
import '../../../providers/fake_auth_provider.dart';
import '../../../providers/data_watch_providers.dart'; // 👈 جديد
import '../../../../domain/entities/task.dart';

class AdminTasksPage extends ConsumerWidget {
  const AdminTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(adminTasksProvider);
    final repo = ref.watch(tasksRepoProvider);
    final admin = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('مهام الأدمن')),
      body: tasks.when(
        data:
            (list) =>
                list.isEmpty
                    ? const Center(child: Text('لا توجد مهام بعد'))
                    : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final t = list[i];
                        return ListTile(
                          leading: _statusDot(t.status),
                          title: Text(t.title),
                          subtitle: Text(
                            '${t.assignedTo} • ${_statusLabel(t.status)}',
                          ),
                          trailing: Text(_priorityLabel(t.priority)),
                          onTap: () => _openTask(context, t),
                        );
                      },
                    ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createTaskSheet(context, ref, admin?.uid ?? ''),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _statusDot(TaskStatus s) {
    Color c = switch (s) {
      TaskStatus.todo => Colors.grey,
      TaskStatus.inProgress => Colors.orange,
      TaskStatus.done => Colors.green,
    };
    return CircleAvatar(radius: 8, backgroundColor: c);
  }

  String _statusLabel(TaskStatus s) => switch (s) {
    TaskStatus.todo => 'جديد',
    TaskStatus.inProgress => 'قيد التنفيذ',
    TaskStatus.done => 'منتهٍ',
  };

  String _priorityLabel(TaskPriority p) => switch (p) {
    TaskPriority.low => 'منخفض',
    TaskPriority.normal => 'عادي',
    TaskPriority.high => 'عالي',
  };

  void _openTask(BuildContext context, Task t) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TaskDetailPage(task: t, isAdmin: true),
      ),
    );
  }

  Future<void> _createTaskSheet(
    BuildContext context,
    WidgetRef ref,
    String adminUid,
  ) async {
    final title = TextEditingController();
    final desc = TextEditingController();
    TaskPriority prio = TaskPriority.normal;
    String? selectedWorkerId;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder:
          (_) => Consumer(
            builder: (ctx, ref2, __) {
              final workersAsync = ref2.watch(approvedWorkersUsersProvider);

              return StatefulBuilder(
                builder: (ctx, setSBState) {
                  final bottom = MediaQuery.of(ctx).viewInsets.bottom + 16;

                  Widget workerField = workersAsync.when(
                    loading:
                        () => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: LinearProgressIndicator(),
                        ),
                    error:
                        (e, _) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'خطأ بتحميل قائمة العمال: $e',
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                    data: (users) {
                      if (users.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'لا يوجد عمّال معتمدون. أنشئ/وافق على عمّال أولاً.',
                          ),
                        );
                      }
                      // اختر أول عامل كقيمة افتراضية إن لم يُحدَّد بعد
                      selectedWorkerId ??= users.first.uid;

                      return DropdownButtonFormField<String>(
                        value: selectedWorkerId,
                        decoration: const InputDecoration(
                          labelText: 'العامل',
                          border: OutlineInputBorder(),
                        ),
                        items:
                            users.map((u) {
                              final name =
                                  '${u.firstName} ${u.lastName}'.trim().isEmpty
                                      ? u.email
                                      : '${u.firstName} ${u.lastName}';
                              return DropdownMenuItem(
                                value: u.uid,
                                child: Text(
                                  name, 
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                        onChanged:
                            (v) => setSBState(() => selectedWorkerId = v),
                      );
                    },
                  );

                  return Padding(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 16,
                      bottom: bottom,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'مهمة جديدة',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: title,
                            decoration: const InputDecoration(
                              labelText: 'العنوان',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: desc,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'الوصف',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // 👇 كان TextField للـ workerId — صار ComboBox
                          workerField,
                          const SizedBox(height: 8),
                          DropdownButtonFormField<TaskPriority>(
                            value: prio,
                            decoration: const InputDecoration(
                              labelText: 'الأولوية',
                              border: OutlineInputBorder(),
                            ),
                            items:
                                TaskPriority.values
                                    .map(
                                      (p) => DropdownMenuItem(
                                        value: p,
                                        child: Text(p.name),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (v) => prio = v ?? TaskPriority.normal,
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              onPressed: () async {
                                final t = title.text.trim();
                                final a = selectedWorkerId;
                                if (t.isEmpty || a == null) return;
                                await ref
                                    .read(tasksRepoProvider)
                                    .createTask(
                                      title: t,
                                      description: desc.text.trim(),
                                      assignedTo: a,
                                      createdBy: adminUid,
                                      priority: prio,
                                    );
                                if (ctx.mounted) Navigator.pop(ctx);
                              },
                              child: const Text('إنشاء'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
    );
  }
}

class _TaskDetailPage extends ConsumerWidget {
  final Task task;
  final bool isAdmin;
  const _TaskDetailPage({required this.task, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(taskNotesProvider(task.id));
    final repo = ref.watch(tasksRepoProvider);

    return Scaffold(
      appBar: AppBar(title: Text(task.title)),
      body: Column(
        children: [
          ListTile(
            title: Text(task.description.isEmpty ? 'لا وصف' : task.description),
            subtitle: Text('للعامل: ${task.assignedTo}'),
            trailing: PopupMenuButton<TaskStatus>(
              onSelected: (s) => repo.updateTaskStatus(task.id, s),
              itemBuilder:
                  (_) => const [
                    PopupMenuItem(value: TaskStatus.todo, child: Text('جديد')),
                    PopupMenuItem(
                      value: TaskStatus.inProgress,
                      child: Text('قيد التنفيذ'),
                    ),
                    PopupMenuItem(value: TaskStatus.done, child: Text('منتهٍ')),
                  ],
              child: const Icon(Icons.more_vert),
            ),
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
          _AddNoteBar(
            taskId: task.id,
            authorRole: isAdmin ? 'admin' : 'worker',
          ),
        ],
      ),
    );
  }
}

class _AddNoteBar extends ConsumerStatefulWidget {
  final String taskId;
  final String authorRole;
  const _AddNoteBar({required this.taskId, required this.authorRole});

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
                hintText: 'أضف ملاحظة...',
                contentPadding: EdgeInsets.all(12),
              ),
              onChanged: (_) => setState(() {}), // 👈 لتفعيل زر الإرسال
            ),
          ),
          IconButton(
            onPressed:
                _busy || (_c.text.trim().isEmpty)
                    ? null
                    : () async {
                      setState(() => _busy = true);
                      await ref
                          .read(tasksRepoProvider)
                          .addNote(
                            taskId: widget.taskId,
                            authorId: me?.uid ?? 'unknown',
                            authorRole: widget.authorRole,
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
