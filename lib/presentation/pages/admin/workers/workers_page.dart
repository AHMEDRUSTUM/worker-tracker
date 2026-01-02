import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

import '../../../providers/repository_providers.dart';
import '../../../providers/data_watch_providers.dart';
import '../../../../domain/entities/site.dart';
import '../../../../domain/entities/worker.dart';
import '../../../../domain/entities/user_doc.dart';

class WorkersPage extends ConsumerWidget {
  const WorkersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(approvedWorkersUsersProvider);
    final workersAsync = ref.watch(workersStreamProvider);
    final sitesAsync = ref.watch(sitesStreamProvider);
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    // حالة التحميل
    if (usersAsync.isLoading || workersAsync.isLoading || sitesAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // حالة الخطأ
    final error = usersAsync.error ?? workersAsync.error ?? sitesAsync.error;
    if (error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text('${l10n.error}: $error', textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    final users = usersAsync.value ?? const <UserDoc>[];
    final workers = workersAsync.value ?? const <Worker>[];
    final sites = sitesAsync.value ?? const <Site>[];

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(l10n.workersManagement), // 'إدارة العمال'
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
      body: _WorkersList(users: users, workers: workers, sites: sites),
    );
  }
}

class _WorkersList extends ConsumerWidget {
  final List<UserDoc> users;
  final List<Worker> workers;
  final List<Site> sites;

  const _WorkersList({
    required this.users,
    required this.workers,
    required this.sites,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersById = {for (final w in workers) w.id: w};
    final sitesById = {for (final s in sites) s.id: s};
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    if (users.isEmpty) {
      return _buildEmptyState(
        icon: Icons.people_outline,
        message: l10n.noApprovedWorkers, // 'لا يوجد عمال...'
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final u = users[i];
        final existingWorker = workersById[u.uid];
        
        // جلب اسم الموقع
        String siteName = l10n.siteNotAssigned; // '— غير معين'
        bool hasSite = false;
        if (existingWorker != null) {
          final site = sitesById[existingWorker.siteId];
          if (site != null) {
            siteName = site.name;
            hasSite = true;
          } else if (existingWorker.siteId.isNotEmpty) {
             siteName = l10n.unknownSite; // 'موقع غير معروف'
          }
        }

        return _WorkerCard(
          user: u,
          siteName: siteName,
          hasSite: hasSite,
          l10n: l10n, // تمرير الترجمة للكارت
          onAssignSite: () async {
            if (sites.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.noSitesRegistered)),
              );
              return;
            }

            final chosen = await _pickSite(context, sites, l10n, initial: existingWorker?.siteId);
            if (chosen == null) return;

            try {
              await ref.read(workersRepoProvider).assignSite(u.uid, chosen.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.assignSuccess(chosen.name, u.firstName)), // رسالة مترجمة مع متغيرات
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${l10n.assignError}: $e'), backgroundColor: Colors.red),
                );
              }
            }
          },
        );
      },
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Future<Site?> _pickSite(BuildContext context, List<Site> sites, AppLocalizations l10n, {String? initial}) async {
    Site selected = initial == null
        ? sites.first
        : sites.firstWhere((s) => s.id == initial, orElse: () => sites.first);

    return await showModalBottomSheet<Site>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.selectSiteTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), // 'تعيين موقع'
                  const SizedBox(height: 16),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Site>(
                        value: selected,
                        isExpanded: true,
                        items: sites.map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => selected = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, null),
                          style: OutlinedButton.styleFrom(
                             padding: const EdgeInsets.symmetric(vertical: 14),
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(l10n.cancelSelection), // 'إلغاء'
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, selected),
                          style: FilledButton.styleFrom(
                             padding: const EdgeInsets.symmetric(vertical: 14),
                             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: Text(l10n.saveAssignment), // 'حفظ'
                        ),
                      ),
                    ],
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _WorkerCard extends StatelessWidget {
  final UserDoc user;
  final String siteName;
  final bool hasSite;
  final VoidCallback onAssignSite;
  final AppLocalizations l10n;

  const _WorkerCard({
    required this.user,
    required this.siteName,
    required this.hasSite,
    required this.onAssignSite,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = '${user.firstName} ${user.lastName}'.trim();
    // استخدام نص افتراضي مترجم إذا كان المسمى فارغاً
    final jobTitle = user.jobTitle.isEmpty ? l10n.fieldWorker : user.jobTitle; 

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName.isEmpty ? user.email : displayName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        jobTitle,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onAssignSite,
                  icon: const Icon(Icons.edit_location_alt_outlined),
                  color: theme.colorScheme.primary,
                  tooltip: l10n.changeSite, // 'تغيير الموقع'
                )
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.business, 
                      size: 16, 
                      color: hasSite ? Colors.grey.shade700 : Colors.grey.shade400
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.currentWorkSite, // 'موقع العمل الحالي:'
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600)
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasSite ? Colors.blue.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: hasSite ? Colors.blue.withOpacity(0.3) : Colors.red.withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    siteName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: hasSite ? Colors.blue.shade800 : Colors.red.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}