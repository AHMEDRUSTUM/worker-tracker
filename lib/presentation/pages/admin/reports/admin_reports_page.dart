import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

import 'package:worker_tracker/core/utils/time_utils.dart';
import '../../../providers/data_watch_providers.dart';
import '../../../providers/reports_providers.dart';
import '../../../../domain/repositories/reports_repository.dart';
import '../../../../domain/entities/daily_report.dart';

class AdminReportsPage extends ConsumerStatefulWidget {
  const AdminReportsPage({super.key});

  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 7));
  DateTime _to = DateTime.now();
  String? _workerId;

  int _ymd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: Colors.black87),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
      });
    }
  }

  Future<void> _exportCsv(List<DailyReport> list, Map<String, String> workerNames) async {
    // العناوين بالإنجليزية دائماً في ملف الـ CSV لضمان التوافق
    final headers = ['Worker Name', 'Date', 'Effective Time', 'Seconds', 'Sessions Count'];
    final rows = <List<String>>[];
    for (final r in list) {
      final y = r.yyyymmdd ~/ 10000;
      final m = (r.yyyymmdd % 10000) ~/ 100;
      final d = (r.yyyymmdd % 100);
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime(y, m, d));
      
      final name = workerNames[r.workerId] ?? 'Unknown (${r.workerId})';

      rows.add([
        name, 
        dateStr,
        TimeUtils.formatHmFromSeconds(r.effectiveSeconds),
        '${r.effectiveSeconds}',
        '${r.sessionsCount}',
      ]);
    }

    final csv = StringBuffer();
    csv.write('\uFEFF'); 
    csv.writeln(headers.join(','));
    for (final row in rows) {
      csv.writeln(row.map((c) => '"${c.replaceAll('"', '""')}"').join(','));
    }
    
    final bytes = Uint8List.fromList(utf8.encode(csv.toString()));
    final file = XFile.fromData(
      bytes,
      name: 'reports_${DateFormat('yyyyMMdd').format(_from)}_${DateFormat('yyyyMMdd').format(_to)}.csv',
      mimeType: 'text/csv',
    );
    await Share.shareXFiles([file], text: 'Daily Reports CSV');
  }

  @override
  Widget build(BuildContext context) {
    final usersA = ref.watch(approvedWorkersUsersProvider);
    final query = ReportsQuery(
      fromYmd: _ymd(_from),
      toYmd: _ymd(_to),
      workerId: _workerId,
    );
    final reportsA = ref.watch(adminReportsProvider(query));
    final l10n = AppLocalizations.of(context)!; // تعريف المترجم

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(l10n.reportsPageTitle), // 'التقارير والإحصائيات'
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        titleTextStyle: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          // 1. قسم الفلاتر
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // اختيار التاريخ
                InkWell(
                  onTap: _pickRange,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.date_range, color: Colors.blueAccent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${DateFormat('yyyy-MM-dd').format(_from)}   ↔   ${DateFormat('yyyy-MM-dd').format(_to)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // اختيار العامل
                usersA.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('${l10n.error}: $e', style: const TextStyle(color: Colors.red)),
                  data: (users) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: _workerId,
                          isExpanded: true,
                          hint: Text(l10n.filterByWorker), // 'تصفية حسب العامل'
                          icon: const Icon(Icons.person_search_outlined),
                          items: [
                            DropdownMenuItem(value: null, child: Text(l10n.showAll)), // 'عرض الكل'
                            ...users.map((u) => DropdownMenuItem(
                                  value: u.uid,
                                  child: Text('${u.firstName} ${u.lastName}'),
                                )),
                          ],
                          onChanged: (v) => setState(() => _workerId = v),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // 2. النتائج
          Expanded(
            child: reportsA.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('${l10n.error}: $e')),
              data: (list) {
                final totalSec = list.fold<int>(0, (s, r) => s + r.effectiveSeconds);
                
                final usersMap = usersA.maybeWhen(
                  data: (users) => {
                    for (final u in users) u.uid: '${u.firstName} ${u.lastName}'.trim()
                  },
                  orElse: () => <String, String>{},
                );

                if (list.isEmpty) {
                  return _buildEmptyState(l10n);
                }

                return Column(
                  children: [
                    _SummaryBar(
                      totalSeconds: totalSec, 
                      onExport: () => _exportCsv(list, usersMap),
                      l10n: l10n,
                    ),
                    
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final r = list[i];
                          final name = usersMap[r.workerId] ?? '${l10n.workerIdPrefix}: ${r.workerId.substring(0, 4)}...';
                          
                          final y = r.yyyymmdd ~/ 10000;
                          final m = (r.yyyymmdd % 10000) ~/ 100;
                          final d = (r.yyyymmdd % 100);
                          final date = DateTime(y, m, d);

                          return _ReportCard(
                            report: r,
                            workerName: name,
                            date: date,
                            l10n: l10n, // تمرير الترجمة
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bar_chart_rounded, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            l10n.noData, // 'لا توجد بيانات'
            style: TextStyle(fontSize: 18, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Widgets
// -----------------------------------------------------------------------------

class _SummaryBar extends StatelessWidget {
  final int totalSeconds;
  final VoidCallback onExport;
  final AppLocalizations l10n;

  const _SummaryBar({required this.totalSeconds, required this.onExport, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.blueAccent.withOpacity(0.1),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.totalHours, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
              const SizedBox(height: 4),
              Text(
                TimeUtils.formatHmFromSeconds(totalSeconds),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueAccent),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: onExport,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: Text(l10n.exportCsv), // 'تصدير CSV'
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final DailyReport report;
  final String workerName;
  final DateTime date;
  final AppLocalizations l10n;

  const _ReportCard({
    required this.report,
    required this.workerName,
    required this.date,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    // تنسيق التاريخ حسب لغة الجهاز
    final localeCode = Localizations.localeOf(context).languageCode;
    final dateStr = DateFormat('yyyy-MM-dd', localeCode).format(date);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    DateFormat('d', localeCode).format(date),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    DateFormat('MMM', localeCode).format(date),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workerName,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 6),
                  
                  Wrap(
                    spacing: 12, 
                    runSpacing: 4, 
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.calendar_today, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          // '4 جلسات'
                          Text('${report.sessionsCount} ${l10n.sessionsCount}', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                TimeUtils.formatHmFromSeconds(report.effectiveSeconds),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}