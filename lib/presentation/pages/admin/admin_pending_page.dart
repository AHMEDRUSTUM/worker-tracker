import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/data_watch_providers.dart';
import '../../providers/repository_providers.dart';
import '../../../domain/entities/user_doc.dart';

class AdminPendingPage extends ConsumerWidget {
  const AdminPendingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingUsersProvider);
    final usersRepo = ref.read(usersRepoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('الطلبات المعلّقة')),
      body: pending.when(
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('لا توجد طلبات معلّقة'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemBuilder: (_, i) => _PendingTile(
              user: list[i],
              onApprove: () async {
                try {
                  await usersRepo.approveUser(list[i].uid);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تمت الموافقة')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('فشل التحديث: $e')),
                    );
                  }
                }
              },
              onReject: () async {
                try {
                  await usersRepo.rejectUser(list[i].uid);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم الرفض')),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('فشل التحديث: $e')),
                    );
                  }
                }
              },
            ),
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemCount: list.length,
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
      ),
    );
  }
}

class _PendingTile extends StatelessWidget {
  final UserDoc user;
  final Future<void> Function() onApprove;
  final Future<void> Function() onReject;
  const _PendingTile({
    required this.user,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final name = '${user.firstName} ${user.lastName}'.trim();
    return ListTile(
      leading: const CircleAvatar(child: Icon(Icons.person_outline)),
      title: Text(name.isEmpty ? user.email : name),
      subtitle: Text(user.email),
      trailing: Wrap(
        spacing: 8,
        children: [
          IconButton(
            tooltip: 'رفض',
            color: Theme.of(context).colorScheme.error,
            onPressed: onReject,
            icon: const Icon(Icons.close),
          ),
          FilledButton.icon(
            onPressed: onApprove,
            icon: const Icon(Icons.check),
            label: const Text('موافقة'),
          ),
        ],
      ),
    );
  }
}
 