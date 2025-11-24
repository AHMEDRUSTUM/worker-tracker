import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/time_utils.dart';
import '../../../domain/entities/session.dart';
import '../../providers/fake_auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/data_watch_providers.dart';

class WorkerSessionsPage extends ConsumerWidget {
  const WorkerSessionsPage({super.key});

  Future<String?> _resolveWorkerId(WidgetRef ref) async {
    final appUser = ref.read(authControllerProvider);
    if (appUser == null) return null;

    final usersRepo = ref.read(usersRepoProvider);
    final u = await usersRepo.getUser(appUser.uid);
    return u?.workerId; // = uid
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<String?>(
      future: _resolveWorkerId(ref),
      builder: (ctx, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final workerId = snap.data;
        if (workerId == null) {
          return const Scaffold(body: Center(child: Text('لا يمكن تحديد هوية العامل.')));
        }
        return _WorkerSessionsContent(workerId: workerId);
      },
    );
  }
}

class _WorkerSessionsContent extends ConsumerWidget {
  final String workerId;
  const _WorkerSessionsContent({required this.workerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(sessionsByWorkerProvider(workerId));

    return Scaffold(
      appBar: AppBar(title: const Text('جلساتي')),
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (sessions) {
          sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));

          final now = DateTime.now();
          final todaySeconds = sessions
              .where((s) =>
                  s.startedAt.year == now.year &&
                  s.startedAt.month == now.month &&
                  s.startedAt.day == now.day)
              .fold<int>(0, (sum, s) => sum + s.effectiveSeconds);

          final weekSeconds = sessions
              .where((s) => s.startedAt.isAfter(now.subtract(const Duration(days: 7))))
              .fold<int>(0, (sum, s) => sum + s.effectiveSeconds);

          return Column(
            children: [
              _TotalsBar(
                today: TimeUtils.formatHmFromSeconds(todaySeconds),
                week: TimeUtils.formatHmFromSeconds(weekSeconds),
              ),
              const Divider(height: 1),
              Expanded(
                child: sessions.isEmpty
                    ? const Center(child: Text('لا توجد جلسات بعد.'))
                    : ListView.separated(
                        itemCount: sessions.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) => _SessionTile(s: sessions[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TotalsBar extends StatelessWidget {
  final String today;
  final String week;
  const _TotalsBar({required this.today, required this.week});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          _chip(label: 'اليوم', value: today, color: Colors.teal),
          const SizedBox(width: 12),
          _chip(label: 'آخر 7 أيام', value: week, color: Colors.indigo),
        ],
      ),
    );
  }

  Widget _chip({required String label, required String value, required MaterialColor color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.shade200),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(color: color.shade800)),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: color.shade900)),
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final Session s;
  const _SessionTile({required this.s});

  @override
  Widget build(BuildContext context) {
    final started = '${s.startedAt.year}-${s.startedAt.month.toString().padLeft(2, '0')}-${s.startedAt.day.toString().padLeft(2, '0')} '
        '${s.startedAt.hour.toString().padLeft(2, '0')}:${s.startedAt.minute.toString().padLeft(2, '0')}';
    final ended = s.endedAt == null
        ? '—'
        : '${s.endedAt!.hour.toString().padLeft(2, '0')}:${s.endedAt!.minute.toString().padLeft(2, '0')}';
    final eff = TimeUtils.formatHmFromSeconds(s.effectiveSeconds);
    final statusText = s.endedAt == null ? 'جارية' : 'منتهية';

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.teal.withOpacity(.15),
        child: Icon(
          s.endedAt == null ? Icons.play_arrow : Icons.stop,
          color: Colors.teal.shade800,
        ),
      ),
      title: Text('بدأت: $started'),
      subtitle: Text('انتهت: $ended • الحالة: $statusText'),
      trailing: Text(eff, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
