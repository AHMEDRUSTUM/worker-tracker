import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:worker_tracker/presentation/pages/admin/pending/pending_page.dart';
import 'package:worker_tracker/presentation/pages/admin/reports/admin_reports_page.dart';
import '../../providers/fake_auth_provider.dart';
import '../../providers/data_watch_providers.dart';
import '../../widgets/admin_workers_map.dart';

import 'sites/sites_page.dart';
import 'workers/workers_page.dart';
import 'tasks/admin_tasks_page.dart';

class AdminHomePage extends ConsumerWidget {
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.read(authControllerProvider.notifier);
    
    // مراقبة البيانات للأرقام
    final pendingCount = ref.watch(pendingUsersProvider).maybeWhen(data: (l) => l.length, orElse: () => 0);
    final sitesCount = ref.watch(sitesProvider).maybeWhen(data: (l) => l.length, orElse: () => 0);
    final workersCount = ref.watch(workersProvider).maybeWhen(data: (l) => l.length, orElse: () => 0);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // خلفية هادئة
      appBar: AppBar(
        title: const Text('لوحة التحكم المركزية'),
        centerTitle: true, // العنوان في المنتصف
        backgroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: Colors.black87,
          fontWeight: FontWeight.w900,
          fontSize: 20,
        ),
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.admin_panel_settings, color: Colors.blueGrey),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: auth.logout,
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20),
              tooltip: 'تسجيل الخروج',
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, // لضمان تمدد العناصر
            children: [
              
              // 1. قسم الترحيب والوظائف (في المنتصف)
              Column(
                children: [
                  const CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.white,
                    backgroundImage: AssetImage('assets/admin_avatar.png'), // يمكن استبدالها بأيقونة
                    child: Icon(Icons.person, size: 40, color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'مرحباً بك، المدير العام',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  // الوصف الوظيفي (عناوين المهام)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'إدارة الموارد • المراقبة الحية • إصدار التقارير',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // 2. بطاقات الإحصائيات (Stats)
              const Center(
                child: Text(
                  'نظرة عامة على النظام',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'الطلبات',
                      value: pendingCount.toString(),
                      icon: Icons.person_add_alt_1_rounded,
                      color: Colors.orange,
                      bgOpacity: 0.1,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPendingPage())),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'العمال',
                      value: workersCount.toString(),
                      icon: Icons.people_alt_rounded,
                      color: Colors.blue,
                      bgOpacity: 0.1,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkersPage())),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'المواقع',
                      value: sitesCount.toString(),
                      icon: Icons.business_rounded,
                      color: Colors.teal,
                      bgOpacity: 0.1,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SitesPage())),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // 3. الخريطة (Map)
              const Center(
                child: Text(
                  'الخريطة المباشرة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                height: 220,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.blue.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      const AdminWorkersMap(height: double.infinity),
                      // زر عائم فوق الخريطة
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.circle, size: 8, color: Colors.green),
                              SizedBox(width: 6),
                              Text('تحديث حي', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // 4. الإجراءات السريعة (Grid)
              const Center(
                child: Text(
                  ' الخدمات الإدارية',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.1, // نسبة ممتازة لمنع Overflow
                children: [
                  _ActionCard(
                    title: 'إدارة المهام',
                    subtitle: 'توزيع ومتابعة',
                    icon: Icons.assignment_rounded,
                    color: Colors.purple,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminTasksPage())),
                  ),
                  _ActionCard(
                    title: 'التقارير',
                    subtitle: 'سجلات الحضور',
                    icon: Icons.insert_chart_rounded,
                    color: Colors.indigo,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminReportsPage())),
                  ),
                  _ActionCard(
                    title: 'الموظفين',
                    subtitle: 'تعديل البيانات',
                    icon: Icons.manage_accounts_rounded,
                    color: Colors.blueAccent,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkersPage())),
                  ),
                  _ActionCard(
                    title: 'المواقع',
                    subtitle: 'إضافة مناطق',
                    icon: Icons.map_rounded,
                    color: Colors.green,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SitesPage())),
                  ),
                ],
              ),
              
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Widgets (Components)
// -----------------------------------------------------------------------------

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final double bgOpacity;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.bgOpacity = 0.1,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(bgOpacity),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey.shade900,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.blueGrey.shade400,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    super.key, // Good practice to include super.key
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24), // زوايا أكثر استدارة
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              // المحاذاة للبداية (يمين في العربية) تعطي شكلاً أرتب
              crossAxisAlignment: CrossAxisAlignment.start,
              // توزيع المساحة: الأيقونة في الأعلى والنصوص في الأسفل
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 1. الأيقونة بخلفية ملونة
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle, // شكل دائري للأيقونة أجمل
                  ),
                  child: Icon(icon, color: color, size: 26),
                ),
                
                // 2. النصوص
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16, // تكبير الخط قليلاً
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                        height: 1.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade400,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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