import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl; // لتنسيق التواريخ بشكل احترافي

import '../../../core/utils/time_utils.dart';
import '../../../domain/entities/session.dart';
import '../../providers/fake_auth_provider.dart';
import '../../providers/data_watch_providers.dart';

class WorkerSessionsPage extends ConsumerWidget {
  const WorkerSessionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. الحصول على هوية العامل بشكل متزامن إذا أمكن
    final authState = ref.watch(authControllerProvider);
    
    // إذا لم يكن هناك مستخدم مسجل، نعرض شاشة فارغة أو تحميل
    if (authState == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final workerId = authState.workerId ?? authState.uid;

    // 2. مراقبة الجلسات
    final sessionsAsync = ref.watch(sessionsByWorkerProvider(workerId));

    return Scaffold(
      backgroundColor: Colors.grey.shade50, // خلفية فاتحة عصرية
      appBar: AppBar(
        title: const Text('سجل الحضور والانصراف'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: const TextStyle(
            color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('حدث خطأ: $e')),
        data: (originalSessions) {
          if (originalSessions.isEmpty) {
            return _buildEmptyState();
          }

          // 3. معالجة البيانات (Business Logic)
          // نقوم بإنشاء نسخة لترتيبها حتى لا نعدل القائمة الأصلية
          final sessions = List<Session>.of(originalSessions)
            ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

          // حساب الإجماليات
          final now = DateTime.now();
          final todaySeconds = sessions
              .where((s) => _isSameDay(s.startedAt, now))
              .fold<int>(0, (sum, s) => sum + s.effectiveSeconds);

          final weekSeconds = sessions
              .where((s) =>
                  s.startedAt.isAfter(now.subtract(const Duration(days: 7))))
              .fold<int>(0, (sum, s) => sum + s.effectiveSeconds);

          // تجميع الجلسات حسب اليوم للعرض (Grouping)
          final groupedSessions = _groupSessionsByDate(sessions);

          return CustomScrollView(
            slivers: [
              // قسم الإحصائيات العلوية
              SliverToBoxAdapter(
                child: _StatsHeader(
                  todaySeconds: todaySeconds,
                  weekSeconds: weekSeconds,
                ),
              ),
              
              // عرض القائمة مجمعة حسب التاريخ
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final dateKey = groupedSessions.keys.elementAt(index);
                      final daySessions = groupedSessions[dateKey]!;
                      return _DaySection(date: dateKey, sessions: daySessions);
                    },
                    childCount: groupedSessions.length,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // دالة مساعدة لمقارنة الأيام
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // تجميع الجلسات في Map حسب التاريخ (بدون الوقت)
  Map<DateTime, List<Session>> _groupSessionsByDate(List<Session> sessions) {
    final Map<DateTime, List<Session>> groups = {};
    for (var s in sessions) {
      final date = DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day);
      if (groups[date] == null) groups[date] = [];
      groups[date]!.add(s);
    }
    return groups;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history_toggle_off, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'لا يوجد سجل حضور بعد',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Widgets Components (مكونات الواجهة)
// -----------------------------------------------------------------------------

class _StatsHeader extends StatelessWidget {
  final int todaySeconds;
  final int weekSeconds;

  const _StatsHeader({required this.todaySeconds, required this.weekSeconds});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              offset: const Offset(0, 4),
              blurRadius: 10),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              label: 'ساعات اليوم',
              value: TimeUtils.formatHmFromSeconds(todaySeconds),
              icon: Icons.today,
              color: Colors.teal,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              label: 'آخر 7 أيام',
              value: TimeUtils.formatHmFromSeconds(weekSeconds),
              icon: Icons.date_range,
              color: Colors.indigo,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final MaterialColor color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: color.shade700),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color.shade800, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color.shade900,
            ),
          ),
        ],
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  final DateTime date;
  final List<Session> sessions;

  const _DaySection({required this.date, required this.sessions});

  @override
  Widget build(BuildContext context) {
    // تنسيق التاريخ (مثال: الاثنين، 27 نوفمبر)
    final dateStr = intl.DateFormat.yMMMMEEEEd('ar').format(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text(
            dateStr,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        ...sessions.map((s) => _SessionCard(s: s)),
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  final Session s;
  const _SessionCard({required this.s});

  @override
  Widget build(BuildContext context) {
    final isOngoing = s.endedAt == null;
    final duration = TimeUtils.formatHmFromSeconds(s.effectiveSeconds);
    
    // تنسيق الوقت (مثال: 08:30 AM)
    final timeFormat = intl.DateFormat.jm('ar'); 
    final startStr = timeFormat.format(s.startedAt);
    final endStr = s.endedAt != null ? timeFormat.format(s.endedAt!) : '—';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // الشريط الجانبي الملون
            Container(
              width: 6,
              decoration: BoxDecoration(
                color: isOngoing ? Colors.green : Colors.grey.shade400,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // وقت البدء والانتهاء
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildTimeRow(Icons.login, 'دخول', startStr),
                            const SizedBox(height: 8),
                            _buildTimeRow(Icons.logout, 'خروج', endStr),
                          ],
                        ),
                        
                        // مدة الجلسة والحالة
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                             Text(
                              duration,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isOngoing
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isOngoing ? 'جارية الان' : 'مكتملة',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isOngoing
                                      ? Colors.green
                                      : Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow(IconData icon, String label, String time) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade400),
        const SizedBox(width: 6),
        Text(
          time,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}