import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/repository_providers.dart';
import '../../../providers/data_watch_providers.dart';
import '../../../../domain/entities/site.dart';
import '../../../../domain/entities/worker.dart';
import '../../../../domain/entities/user_doc.dart';

class WorkersPage extends ConsumerWidget {
  const WorkersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync   = ref.watch(approvedWorkersUsersProvider);
    final workersAsync = ref.watch(workersStreamProvider);
    final sitesAsync   = ref.watch(sitesStreamProvider);

    // أي AsyncValue في حالة loading؟
    if (usersAsync.isLoading || workersAsync.isLoading || sitesAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // أي خطأ؟
    final error = usersAsync.error ?? workersAsync.error ?? sitesAsync.error;
    if (error != null) {
      return Scaffold(body: Center(child: Text('خطأ: $error')));
    }

    final users   = usersAsync.value ?? const <UserDoc>[];
    final workers = workersAsync.value ?? const <Worker>[];
    final sites   = sitesAsync.value ?? const <Site>[];

    return Scaffold(
      appBar: AppBar(title: const Text('العمال')),
      body: _WorkersList(users: users, workers: workers, sites: sites),
    );
  }
}

class _WorkersList extends ConsumerWidget {
  final List<UserDoc> users;   // approved workers from users collection
  final List<Worker> workers;  // workers documents (may be empty)
  final List<Site> sites;

  const _WorkersList({required this.users, required this.workers, required this.sites});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workersById = {for (final w in workers) w.id: w};
    final sitesById   = {for (final s in sites) s.id: s};

    if (users.isEmpty) {
      return const Center(child: Text('لا يوجد عمّال موافَق عليهم بعد.'));
    }
    if (sites.isEmpty) {
      return const Center(child: Text('لا توجد مواقع. أنشئ موقعًا أولًا.'));
    }

    return ListView.separated(
      itemCount: users.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final u = users[i];
        final existingWorker = workersById[u.uid];
        final siteName = existingWorker == null
            ? '— لم يُعيَّن موقع'
            : (sitesById[existingWorker.siteId]?.name ?? existingWorker.siteId);

        return ListTile(
          leading: CircleAvatar(
            child: Text(
              (u.firstName.isNotEmpty ? u.firstName[0] : 'ع'),
            ),
          ),
          title: Text('${u.firstName} ${u.lastName}'),
          subtitle: Text('المسمّى: ${u.jobTitle.isEmpty ? '—' : u.jobTitle} • الموقع: $siteName'),
          trailing: FilledButton(
            onPressed: () async {
              final chosen = await _pickSite(context, sites, initial: existingWorker?.siteId);
              if (chosen == null) return;
              await ref.read(workersRepoProvider).assignSite(u.uid, chosen.id); // upsert
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم تعيين ${chosen.name} لـ ${u.firstName}')),
                );
              }
            },
            child: Text(existingWorker == null ? 'تعيين موقع' : 'تغيير الموقع'),
          ),
        );
      },
    );
  }

  Future<Site?> _pickSite(BuildContext context, List<Site> sites, {String? initial}) async {
    Site? selected = initial == null
        ? (sites.isNotEmpty ? sites.first : null)
        : sites.firstWhere((s) => s.id == initial, orElse: () => sites.first);

    return await showModalBottomSheet<Site>(
      context: context,
      showDragHandle: true,
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('اختر موقعًا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<Site>(
                value: selected,
                items: sites.map((s) => DropdownMenuItem(value: s, child: Text(s.name))).toList(),
                onChanged: (v) => selected = v,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, null),
                      child: const Text('إلغاء'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, selected),
                      child: const Text('تأكيد'),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }
}
