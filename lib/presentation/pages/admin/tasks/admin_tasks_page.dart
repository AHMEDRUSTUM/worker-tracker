import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

import '../../../providers/tasks_providers.dart';
import '../../../providers/fake_auth_provider.dart';
import '../../../providers/data_watch_providers.dart';
import '../../../../domain/entities/task.dart';

class AdminTasksPage extends ConsumerWidget {
  const AdminTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(adminTasksProvider);
    final repo = ref.watch(tasksRepoProvider);
    final workersAsync = ref.watch(approvedWorkersUsersProvider);
    final admin = ref.watch(authControllerProvider);
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(l10n.adminTasksTitle), // 'إدارة المهام'
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: tasks.when(
        data: (list) {
            final workerNames = workersAsync.maybeWhen(
            data: (users) => {
              for (final u in users) 
                u.uid: '${u.firstName} ${u.lastName}'.trim()
            },
            orElse: () => <String, String>{},
          );
          if (list.isEmpty) {
            return _buildEmptyState(l10n);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final t = list[i];
              final assignedName = workerNames[t.assignedTo] ?? t.assignedTo;
            return _AdminTaskCard(
                task: t, 
                l10n: l10n,
                workerName: assignedName, // 👈 تمرير الاسم
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${l10n.error}: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createTaskSheet(context, ref, admin?.uid ?? ''),
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add_task, color: Colors.white),
        label: Text(l10n.newTask, style: const TextStyle(color: Colors.white)), // 'مهمة جديدة'
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.playlist_add_check_circle, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            l10n.noTasks, // 'لا توجد مهام'
            style: TextStyle(fontSize: 18, color: Colors.grey.shade500),
          ),
        ],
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
    final l10n = AppLocalizations.of(context)!; // الترجمة داخل النافذة

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 20),
              Text(l10n.createNewTask, // 'إنشاء مهمة جديدة'
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              
              // حقول الإدخال
              TextField(
                controller: title,
                decoration: InputDecoration(
                  labelText: l10n.taskTitleHint, // 'عنوان المهمة'
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: desc,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.taskDescHint, // 'تفاصيل المهمة'
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 16),
              
              // اختيار العامل
              Consumer(builder: (ctx, ref2, __) {
                final workersAsync = ref2.watch(approvedWorkersUsersProvider);
                return workersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('${l10n.error}: $e', style: const TextStyle(color: Colors.red)),
                  data: (users) {
                    if (users.isEmpty) return Text(l10n.noWorkersAvailable); // 'لا يوجد عمال'
                    return DropdownButtonFormField<String>(
                      decoration: InputDecoration(
                        labelText: l10n.selectWorker, // 'إسناد إلى'
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.person_search),
                      ),
                      value: selectedWorkerId,
                      items: users.map((u) {
                        final name = '${u.firstName} ${u.lastName}'.trim();
                        return DropdownMenuItem(
                          value: u.uid,
                          child: Text(name.isEmpty ? u.email : name),
                        );
                      }).toList(),
                      onChanged: (v) => selectedWorkerId = v,
                    );
                  },
                );
              }),
              
              const SizedBox(height: 16),
              
              // الأولوية
              DropdownButtonFormField<TaskPriority>(
                value: prio,
                decoration: InputDecoration(
                  labelText: l10n.priorityLabel, // 'درجة الأهمية'
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.flag_outlined),
                ),
                items: TaskPriority.values.map((p) {
                  return DropdownMenuItem(
                    value: p,
                    child: Text(_priorityLabel(p, l10n)),
                  );
                }).toList(),
                onChanged: (v) => prio = v ?? TaskPriority.normal,
              ),
              
              const SizedBox(height: 32),
              
              // زر الإنشاء
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: () async {
                    final t = title.text.trim();
                    if (t.isEmpty || selectedWorkerId == null) return;
                    
                    Navigator.pop(context); 
                    
                    try {
                      await ref.read(tasksRepoProvider).createTask(
                            title: t,
                            description: desc.text.trim(),
                            assignedTo: selectedWorkerId!,
                            createdBy: adminUid,
                            priority: prio,
                          );
                      if (context.mounted) {
                         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.taskCreatedSuccess)));
                      }
                    } catch (e) {
                      // معالجة الخطأ
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(l10n.sendRequest, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), // 'إرسال'
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _priorityLabel(TaskPriority p, AppLocalizations l10n) => switch (p) {
        TaskPriority.low => l10n.priorityLow,
        TaskPriority.normal => l10n.priorityNormal,
        TaskPriority.high => l10n.priorityHigh,
      };
}

// -----------------------------------------------------------------------------
// بطاقة المهمة
// -----------------------------------------------------------------------------
class _AdminTaskCard extends StatelessWidget {
  final Task task;
  final AppLocalizations l10n;
  final String workerName;
  const _AdminTaskCard({required this.task, required this.l10n, required this.workerName});

  Color _getStatusColor(TaskStatus s) => switch (s) {
        TaskStatus.todo => Colors.blueGrey,
        TaskStatus.inProgress => Colors.orange,
        TaskStatus.done => Colors.green,
      };

  String _getStatusLabel(TaskStatus s) => switch (s) {
        TaskStatus.todo => l10n.statusTodo,
        TaskStatus.inProgress => l10n.statusInProgress,
        TaskStatus.done => l10n.statusDone,
      };
      
  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(task.status);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _TaskDetailPage(task: task, isAdmin: true),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // العنوان
                    Expanded(
                      child: Text(
                        task.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    // الأولوية
                    if (task.priority == TaskPriority.high)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.priority_high, size: 14, color: Colors.red),
                            Text(l10n.priorityHigh, style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person_outline, size: 16, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      '${l10n.taskAssignedTo}: $workerName',
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _getStatusLabel(task.status),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey.shade400),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// صفحة التفاصيل
// -----------------------------------------------------------------------------
class _TaskDetailPage extends ConsumerWidget {
  final Task task;
  final bool isAdmin;
  const _TaskDetailPage({required this.task, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(taskNotesProvider(task.id));
    final repo = ref.watch(tasksRepoProvider);
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    // Helper function for menu items
    String statusLabel(TaskStatus s) => switch (s) {
      TaskStatus.todo => l10n.statusTodo,
      TaskStatus.inProgress => l10n.statusInProgress,
      TaskStatus.done => l10n.statusDone,
    };

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(l10n.taskDetailsPage), // 'تفاصيل المهمة'
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
        actions: [
          PopupMenuButton<TaskStatus>(
            onSelected: (s) => repo.updateTaskStatus(task.id, s),
            icon: const Icon(Icons.edit_attributes, color: Colors.blueAccent),
            itemBuilder: (_) => [
              PopupMenuItem(value: TaskStatus.todo, child: Text('${l10n.changeStatusTo}: ${l10n.statusTodo}')),
              PopupMenuItem(value: TaskStatus.inProgress, child: Text('${l10n.changeStatusTo}: ${l10n.statusInProgress}')),
              PopupMenuItem(value: TaskStatus.done, child: Text('${l10n.changeStatusTo}: ${l10n.statusDone}')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // رأس الصفحة
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.grey.shade50,
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  task.description.isEmpty ? l10n.noDescription : task.description, // 'لا يوجد وصف'
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          
          // قسم المحادثة
          Expanded(
            child: notes.when(
              data: (list) {
                if (list.isEmpty) {
                  return Center(child: Text(l10n.noNotes, style: TextStyle(color: Colors.grey.shade400)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final n = list[i];
                    final isMe = n.authorRole == 'admin'; 
                    return _NoteBubble(note: n, isMe: isMe, l10n: l10n);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('${l10n.error}: $e')),
            ),
          ),
          
          // شريط الكتابة
          _AddNoteBar(
            taskId: task.id,
            authorRole: isAdmin ? 'admin' : 'worker',
          ),
        ],
      ),
    );
  }
}

class _NoteBubble extends StatelessWidget {
  final dynamic note;
  final bool isMe;
  final AppLocalizations l10n;

  const _NoteBubble({required this.note, required this.isMe, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isMe ? Colors.black87 : Colors.grey.shade200,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: isMe ? const Radius.circular(12) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Text(
                l10n.fieldWorker, // 'العامل'
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 2),
            ],
            Text(
              note.text,
              style: TextStyle(fontSize: 14, color: isMe ? Colors.white : Colors.black87),
            ),
          ],
        ),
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
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: _c,
                decoration: InputDecoration(
                  hintText: l10n.addNote, // 'أضف ملاحظة...'
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: _c.text.trim().isEmpty ? Colors.grey : Colors.blueAccent,
            child: IconButton(
              icon: _busy 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.send, color: Colors.white, size: 20),
              onPressed: _busy || _c.text.trim().isEmpty
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      await ref.read(tasksRepoProvider).addNote(
                            taskId: widget.taskId,
                            authorId: me?.uid ?? 'unknown',
                            authorRole: widget.authorRole,
                            text: _c.text.trim(),
                          );
                      _c.clear();
                      setState(() => _busy = false);
                    },
            ),
          ),
        ],
      ),
    );
  }
}