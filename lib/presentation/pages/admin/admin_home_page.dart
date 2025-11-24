import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:worker_tracker/presentation/pages/admin/reports/admin_reports_page.dart';
import '../../providers/fake_auth_provider.dart';
import '../../providers/data_watch_providers.dart';
import '../../widgets/stats_card.dart';
import '../../widgets/admin_workers_map.dart';

import 'admin_pending_page.dart';
import 'sites/sites_page.dart';
import 'workers/workers_page.dart';
import 'tasks/admin_tasks_page.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.read(authControllerProvider.notifier);
    final cs = Theme.of(context).colorScheme;

    final pendingA = ref.watch(pendingUsersProvider);
    final sitesA = ref.watch(sitesProvider);
    final workersA = ref.watch(workersProvider);

    final pendingCount = pendingA.maybeWhen(
      data: (l) => l.length,
      orElse: () => null,
    );
    final sitesCount = sitesA.maybeWhen(
      data: (l) => l.length,
      orElse: () => null,
    );
    final workersCount = workersA.maybeWhen(
      data: (l) => l.length,
      orElse: () => null,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة التحكّم'),
        actions: [
          IconButton(
            tooltip: 'التقارير',
            icon: const Icon(Icons.summarize),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminReportsPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'المهام',
            icon: const Icon(Icons.task_alt),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminTasksPage()),
              );
            },
          ),
          IconButton(onPressed: auth.logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: const [
                Text(
                  'مواقع العمّال الآن',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 12),
                AdminWorkersMap(height: 300), // ← الخريطة
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'طلبات معلّقة',
                    value: pendingCount,
                    icon: Icons.pending_actions,
                    color: Colors.orange,
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminPendingPage(),
                          ),
                        ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatsCard(
                    label: 'العمّال',
                    value: workersCount,
                    icon: Icons.group,
                    color: Theme.of(context).colorScheme.primary,
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WorkersPage(),
                          ),
                        ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: StatsCard(
                    label: 'المواقع',
                    value: sitesCount,
                    icon: Icons.place,
                    color: Theme.of(context).colorScheme.tertiary,
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const SitesPage()),
                        ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatsCard(
                    label: 'نشاط قريبًا',
                    value: 0,
                    icon: Icons.timeline,
                    color: Colors.indigo,
                    onTap: null,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'وصول سريع',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                _QuickNav(
                  icon: Icons.pending_actions,
                  label: 'الطلبات',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const AdminPendingPage(),
                      ),
                    );
                  },
                ),
                _QuickNav(
                  icon: Icons.place,
                  label: 'المواقع',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SitesPage()),
                    );
                  },
                ),
                _QuickNav(
                  icon: Icons.group,
                  label: 'العمّال',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WorkersPage()),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'سيُضاف هنا لاحقًا موجز نشاط (جلسات بدأت/انتهت).',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _QuickNav extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickNav({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: cs.primary),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}


