import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

import '../../../../domain/entities/site.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/data_watch_providers.dart';
import 'site_form_page.dart';

class SitesPage extends ConsumerWidget {
  const SitesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sitesAsync = ref.watch(sitesStreamProvider);
    final sitesRepo = ref.read(sitesRepoProvider);
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(l10n.sitesTitle), // 'إدارة المواقع'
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
      body: sitesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('${l10n.error}: $e')),
        data: (sites) {
          if (sites.isEmpty) {
            return _buildEmptyState(l10n);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: sites.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              return _SiteCard(
                site: sites[i],
                l10n: l10n,
                onEdit: () => _navigateToForm(context, sites[i], sitesRepo),
                onDelete: () => _deleteSite(context, sites[i], sitesRepo, l10n),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToForm(context, null, sitesRepo),
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add_location_alt_rounded, color: Colors.white),
        label: Text(l10n.addSite, style: const TextStyle(color: Colors.white)), // 'إضافة موقع'
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.map_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            l10n.noData, // 'لا توجد بيانات'
            style: TextStyle(fontSize: 18, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToForm(BuildContext context, Site? site, dynamic repo) async {
     final result = await Navigator.push<Site>(
      context,
      MaterialPageRoute(builder: (_) => SiteFormPage(initial: site)),
    );
    if (result != null) {
      if (site == null) {
        await repo.createSite(result);
      } else {
        await repo.updateSite(result);
      }
    }
  }

  Future<void> _deleteSite(BuildContext context, Site site, dynamic repo, AppLocalizations l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('${l10n.delete}?'), // 'حذف؟'
        content: Text(site.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await repo.deleteSite(site.id);
    }
  }
}

class _SiteCard extends StatelessWidget {
  final Site site;
  final AppLocalizations l10n;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SiteCard({
    required this.site,
    required this.l10n,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // الأيقونة
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.location_city_rounded, color: Colors.teal),
            ),
            const SizedBox(width: 16),
            
            // المعلومات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    site.name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.radar, size: 14, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text(
                        '${site.radiusMeters.toInt()} ${l10n.meter}', // 'X متر'
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                   Text(
                    '(${site.lat.toStringAsFixed(4)}, ${site.lng.toStringAsFixed(4)})',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
                  ),
                ],
              ),
            ),
            
            // الأزرار
            Row(
              children: [
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded, size: 20),
                  color: Colors.blue,
                  tooltip: l10n.edit,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.blue.withOpacity(0.1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_rounded, size: 20),
                  color: Colors.red,
                  tooltip: l10n.delete,
                   style: IconButton.styleFrom(
                    backgroundColor: Colors.red.withOpacity(0.1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                   ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}