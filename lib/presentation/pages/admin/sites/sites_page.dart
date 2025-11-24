import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:worker_tracker/presentation/widgets/empty_state.dart';
import '../../../../domain/entities/site.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/data_watch_providers.dart';
import 'site_form_page.dart';

class SitesPage extends ConsumerWidget {
  const SitesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sitesAsync = ref.watch(sitesProvider);
    final sitesRepo = ref.watch(sitesRepoProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('المواقع')),
      body: sitesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ: $e')),
        data: (sites) {
          if (sites.isEmpty) {
            return EmptyState(
              icon: Icons.map_outlined,
              title: 'لا مواقع بعد',
              subtitle: 'اضغط على زر "إضافة موقع" لإضافة موقع عمل جديد وتحديد نصف قطره.',
              action: FilledButton.icon(
                icon: const Icon(Icons.add_location_alt),
                label: const Text('إضافة موقع'),
                onPressed: () async {
                  final created = await Navigator.push<Site>(
                    context,
                    MaterialPageRoute(builder: (_) => const SiteFormPage()),
                  );
                  if (created != null) {
                    await sitesRepo.createSite(created);
                  }
                },
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: sites.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final s = sites[i];
              return Card(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cs.primary.withOpacity(.12),
                    foregroundColor: cs.primary,
                    child: const Icon(Icons.place),
                  ),
                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '(${s.lat.toStringAsFixed(5)}, ${s.lng.toStringAsFixed(5)}) • ${s.radiusMeters.toInt()}م',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  trailing: Wrap(
                    spacing: 8,
                    children: [
                      IconButton(
                        tooltip: 'تعديل',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final updated = await Navigator.push<Site>(
                            context,
                            MaterialPageRoute(builder: (_) => SiteFormPage(initial: s)),
                          );
                          if (updated != null) {
                            await sitesRepo.updateSite(updated);
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'حذف',
                        icon: Icon(Icons.delete_outline, color: cs.error),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('حذف الموقع؟'),
                              content: Text('سيتم حذف "${s.name}". هل أنت متأكد؟'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                                FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حذف')),
                              ],
                            ),
                          );
                          if (ok == true) await sitesRepo.deleteSite(s.id);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<Site>(
            context,
            MaterialPageRoute(builder: (_) => const SiteFormPage()),
          );
          if (created != null) {
            await sitesRepo.createSite(created);
          }
        },
        icon: const Icon(Icons.add_location_alt),
        label: const Text('إضافة موقع'),
      ),
    );
  }
}
