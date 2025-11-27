import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/fake_auth_provider.dart';
import '../../providers/tasks_providers.dart';
import '../../../domain/entities/task.dart';

// --- ألوان الحالة (Helper) ---
Color _getStatusColor(TaskStatus s) {
  return switch (s) {
    TaskStatus.todo => Colors.blueGrey,
    TaskStatus.inProgress => Colors.orange,
    TaskStatus.done => Colors.green,
  };
}

String _getStatusLabel(TaskStatus s) {
  return switch (s) {
    TaskStatus.todo => 'جديد',
    TaskStatus.inProgress => 'قيد التنفيذ',
    TaskStatus.done => 'منتهٍ',
  };
}

class WorkerTasksPage extends ConsumerWidget {
  const WorkerTasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authControllerProvider);
    final workerId = me?.workerId ?? me?.uid ?? 'unknown';
    final tasks = ref.watch(workerTasksProvider(workerId));
    final repo = ref.watch(tasksRepoProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.grey.shade50, // خلفية فاتحة جداً
      appBar: AppBar(
        title: const Text('مهامي اليومية'),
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
            ? _buildEmptyState()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) {
                  final t = list[i];
                  return _TaskCard(
                    task: t,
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
        error: (e, _) => Center(child: Text('حدث خطأ: $e')),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.assignment_turned_in_outlined,
              size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'لا توجد مهام حالياً',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 18),
          ),
        ],
      ),
    );
  }
}

// --- ويدجت بطاقة المهمة ---
class _TaskCard extends StatelessWidget {
  final Task task;
  final Function(TaskStatus) onStatusChanged;
  final VoidCallback onTap;

  const _TaskCard({
    required this.task,
    required this.onStatusChanged,
    required this.onTap,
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
                  // الأيقونة الملونة
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.work_outline, color: statusColor),
                  ),
                  const SizedBox(width: 12),
                  // النصوص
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
                  // قائمة الخيارات (تغيير الحالة)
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
              // شارة الحالة (Chip)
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
          Text(_getStatusLabel(s)),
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
    
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('تفاصيل المهمة'),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: Column(
        children: [
          // رأس الصفحة (تفاصيل المهمة)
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
                      label: Text(_getStatusLabel(task.status)),
                      backgroundColor: _getStatusColor(task.status).withOpacity(0.1),
                      labelStyle: TextStyle(color: _getStatusColor(task.status)),
                      side: BorderSide.none,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  task.description.isEmpty
                      ? 'لا يوجد وصف إضافي'
                      : task.description,
                  style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.4),
                ),
              ],
            ),
          ),
          
          // قسم الملاحظات (عنوان)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              children: [
                const Icon(Icons.chat_bubble_outline, size: 20, color: Colors.blue),
                const SizedBox(width: 8),
                Text('الملاحظات والتعليقات', style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.bold)),
              ],
            ),
          ),

          // قائمة الملاحظات
          Expanded(
            child: notes.when(
              data: (list) => list.isEmpty
                  ? Center(child: Text('لا توجد ملاحظات بعد', style: TextStyle(color: Colors.grey.shade400)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final n = list[i];
                        final isMe = n.authorRole == 'worker'; // افتراض أني العامل
                        return _NoteBubble(note: n, isMe: isMe);
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
            ),
          ),
          
          // شريط الإدخال
          _AddNoteBar(taskId: task.id),
        ],
      ),
    );
  }
}

// --- ويدجت فقاعة الملاحظة (شات) ---
class _NoteBubble extends StatelessWidget {
  final dynamic note; // Note entity
  final bool isMe;

  const _NoteBubble({required this.note, required this.isMe});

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
                'المشرف',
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

// --- شريط إضافة ملاحظة ---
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
                  decoration: const InputDecoration(
                    hintText: 'اكتب ملاحظة...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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