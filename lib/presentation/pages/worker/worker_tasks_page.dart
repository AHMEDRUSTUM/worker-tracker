import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

import '../../providers/fake_auth_provider.dart';
import '../../providers/tasks_providers.dart';
import '../../../domain/entities/task.dart';

// --- دوال مساعدة لترجمة الحالة ---
String _getStatusLabel(TaskStatus s, AppLocalizations l10n) {
  return switch (s) {
    TaskStatus.todo => l10n.statusTodo,       // 'جديد'
    TaskStatus.inProgress => l10n.statusInProgress, // 'قيد التنفيذ'
    TaskStatus.done => l10n.statusDone,       // 'منتهٍ'
  };
}

Color _getStatusColor(TaskStatus s) {
  return switch (s) {
    TaskStatus.todo => Colors.blueGrey,
    TaskStatus.inProgress => Colors.orange,
    TaskStatus.done => Colors.green,
  };
}

class WorkerTasksPage extends ConsumerWidget {
  const WorkerTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authControllerProvider);
    final workerId = me?.workerId ?? me?.uid ?? 'unknown';
    final tasks = ref.watch(workerTasksProvider(workerId));
    final repo = ref.read(tasksRepoProvider); // read تكفي هنا للوظائف
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!; // 👈 تعريف المتغير

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(l10n.myDailyTasks), // 'مهامي اليومية'
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: tasks.when(
        data: (list) => list.isEmpty
            ? _buildEmptyState(l10n)
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final t = list[i];
                  return _TaskCard(
                    task: t,
                    l10n: l10n, // تمرير الترجمة
                    onStatusChanged: (s) => repo.updateTaskStatus(t.id, s),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => _WorkerTaskDetail(task: t)),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${l10n.error}: $e')),
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_turned_in_outlined,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            l10n.noTasks, // 'لا توجد مهام'
            style: TextStyle(color: Colors.grey.shade600, fontSize: 18),
          ),
        ],
      ),
    );
  }
}

// --- بطاقة المهمة ---
class _TaskCard extends StatelessWidget {
  final Task task;
  final Function(TaskStatus) onStatusChanged;
  final VoidCallback onTap;
  final AppLocalizations l10n;

  const _TaskCard({
    required this.task,
    required this.onStatusChanged,
    required this.onTap,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(task.status);
    
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.work_outline, color: statusColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13, color: Colors.grey.shade600),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<TaskStatus>(
                    onSelected: onStatusChanged,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.more_vert, color: Colors.grey.shade400),
                    itemBuilder: (_) => [
                      _buildPopupItem(TaskStatus.todo, Icons.circle_outlined),
                      _buildPopupItem(TaskStatus.inProgress, Icons.timelapse),
                      _buildPopupItem(TaskStatus.done, Icons.check_circle),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _getStatusLabel(task.status, l10n), // استخدام دالة الترجمة
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<TaskStatus> _buildPopupItem(TaskStatus s, IconData icon) {
    return PopupMenuItem(
      value: s,
      child: Row(
        children: [
          Icon(icon, size: 18, color: _getStatusColor(s)),
          const SizedBox(width: 8),
          Text(_getStatusLabel(s, l10n)),
        ],
      ),
    );
  }
}

// --- صفحة التفاصيل ---
class _WorkerTaskDetail extends ConsumerWidget {
  final Task task;
  const _WorkerTaskDetail({required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(taskNotesProvider(task.id));
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(l10n.taskDetails), // 'تفاصيل المهمة'
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        task.title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                     Chip(
                      label: Text(_getStatusLabel(task.status, l10n)),
                      backgroundColor: _getStatusColor(task.status).withOpacity(0.1),
                      labelStyle: TextStyle(color: _getStatusColor(task.status)),
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  task.description.isEmpty
                      ? l10n.noDescription // 'لا يوجد وصف'
                      : task.description,
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline, size: 20, color: Colors.blue),
                const SizedBox(width: 8),
                Text(l10n.notesTitle, style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.bold)),
              ],
            ),
          ),

          Expanded(
            child: notes.when(
              data: (list) => list.isEmpty
                  ? Center(child: Text(l10n.noNotes, style: TextStyle(color: Colors.grey.shade400)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final n = list[i];
                        final isMe = n.authorRole == 'worker';
                        return _NoteBubble(note: n, isMe: isMe, l10n: l10n);
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('${l10n.error}: $e')),
            ),
          ),
          
          _AddNoteBar(taskId: task.id),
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
          color: isMe ? Colors.blue.shade50 : Colors.grey.shade100,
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
                l10n.supervisor, // 'المشرف'
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.blue.shade800),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              note.text,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade800),
            ),
          ],
        ),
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
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
      child: SafeArea(
        top: false,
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
                    hintText: l10n.writeNote, // 'اكتب ملاحظة...'
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                onPressed: _busy || _c.text.trim().isEmpty
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                           await ref.read(tasksRepoProvider).addNote(
                                taskId: widget.taskId,
                                authorId: me?.uid ?? 'unknown',
                                authorRole: 'worker',
                                text: _c.text.trim(),
                              );
                          _c.clear();
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}