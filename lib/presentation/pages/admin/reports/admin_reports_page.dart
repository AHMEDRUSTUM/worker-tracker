import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:worker_tracker/core/utils/time_utils.dart';

import '../../../providers/data_watch_providers.dart'; // approvedWorkersUsersProvider
import '../../../providers/reports_providers.dart';
import '../../../../domain/repositories/reports_repository.dart';
import '../../../../domain/entities/daily_report.dart';

class AdminReportsPage extends ConsumerStatefulWidget {
  const AdminReportsPage({super.key});

  @override
  ConsumerState<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends ConsumerState<AdminReportsPage> {
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();
  String? _workerId;

  int _ymd(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (picked != null) {
      setState(() {
        _from = DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
        );
        _to = DateTime(picked.end.year, picked.end.month, picked.end.day);
      });
    }
  }

  Future<void> _exportCsv(List<DailyReport> list) async {
    final headers = [
      'workerId',
      'date',
      'effective(hh:mm)',
      'seconds',
      'sessions',
    ];
    final rows = <List<String>>[];
    for (final r in list) {
      final y = r.yyyymmdd ~/ 10000;
      final m = (r.yyyymmdd % 10000) ~/ 100;
      final d = (r.yyyymmdd % 100);
      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime(y, m, d));
      rows.add([
        r.workerId,
        dateStr,
        TimeUtils.formatHmFromSeconds(r.effectiveSeconds),
        '${r.effectiveSeconds}',
        '${r.sessionsCount}',
      ]);
    }
    final csv = StringBuffer();
    csv.writeln(headers.join(','));
    for (final row in rows) {
      csv.writeln(row.map((c) => '"${c.replaceAll('"', '""')}"').join(','));
    }
    final bytes = Uint8List.fromList(utf8.encode(csv.toString()));
    final file = XFile.fromData(
      bytes,
      name: 'reports.csv',
      mimeType: 'text/csv',
    );
    await Share.shareXFiles([file], text: 'Daily Reports');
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
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('تقارير الحضور اليومية')),
      body: Column(
        children: [
          // فلاتر — تتبدّل بين صف/عمود حسب عرض الشاشة
          Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isNarrow = constraints.maxWidth < 560; // حد بسيط للموبايل
                if (isNarrow) {
                  // عرض ضيّق: عمودي (بدون Expanded لتفادي أخطاء القيود)
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          '${DateFormat('yyyy-MM-dd').format(_from)} → ${DateFormat('yyyy-MM-dd').format(_to)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: _pickRange,
                      ),
                      const SizedBox(height: 8),
                      usersA.when(
                        loading:
                            () => const SizedBox(
                              height: 48,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        error: (e, _) => Text('خطأ بالمستخدمين: $e'),
                        data: (users) {
                          return DropdownButtonFormField<String?>(
                            value: _workerId,
                            isExpanded: true, // يمنع القصّ الأُفقي
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('كلّ العمّال'),
                              ),
                              ...users.map(
                                (u) => DropdownMenuItem(
                                  value: u.uid,
                                  child: Text(
                                    '${u.firstName} ${u.lastName} (${u.uid.substring(0, 6)}…)',
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _workerId = v),
                            decoration: const InputDecoration(
                              labelText: 'العامل',
                              border: OutlineInputBorder(),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                } else {
                  // عرض واسع: صف كما هو مع Expanded
                  return Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.date_range),
                          label: Text(
                            '${DateFormat('yyyy-MM-dd').format(_from)} → ${DateFormat('yyyy-MM-dd').format(_to)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: _pickRange,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: usersA.when(
                          loading:
                              () => const SizedBox(
                                height: 48,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                          error: (e, _) => Text('خطأ بالمستخدمين: $e'),
                          data: (users) {
                            return DropdownButtonFormField<String?>(
                              value: _workerId,
                              isExpanded: true,
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('كلّ العمّال'),
                                ),
                                ...users.map(
                                  (u) => DropdownMenuItem(
                                    value: u.uid,
                                    child: Text(
                                      '${u.firstName} ${u.lastName} (${u.uid.substring(0, 6)}…)',
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (v) => setState(() => _workerId = v),
                              decoration: const InputDecoration(
                                labelText: 'العامل',
                                border: OutlineInputBorder(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                }
              },
            ),
          ),
          const Divider(height: 1),

          // قائمة التقارير
          Expanded(
            child: reportsA.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('خطأ: $e')),
              data: (list) {
                // جهّز خريطة uid -> الاسم الكامل من مزوّد المستخدمين
                final usersMap = usersA.maybeWhen(
                  data:
                      (users) => {
                        for (final u in users)
                          u.uid:
                              [u.firstName, u.lastName]
                                  .where((s) => s.trim().isNotEmpty)
                                  .join(' ')
                                  .trim(),
                      },
                  orElse: () => const <String, String>{},
                );

                final totalSec = list.fold<int>(
                  0,
                  (s, r) => s + r.effectiveSeconds,
                );

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      color: cs.surfaceContainerHighest,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'الإجمالي: ${TimeUtils.formatHmFromSeconds(totalSec)}',
                            ),
                          ),
                          FilledButton.icon(
                            onPressed:
                                list.isEmpty ? null : () => _exportCsv(list),
                            icon: const Icon(Icons.ios_share),
                            label: const Text('تصدير CSV'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child:
                          list.isEmpty
                              ? const Center(
                                child: Text('لا نتائج ضمن الفلترة.'),
                              )
                              : ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                itemCount: list.length,
                                separatorBuilder:
                                    (_, __) => const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final r = list[i];
                                  final y = r.yyyymmdd ~/ 10000;
                                  final m = (r.yyyymmdd % 10000) ~/ 100;
                                  final d = (r.yyyymmdd % 100);
                                  final dateStr = DateFormat(
                                    'yyyy-MM-dd',
                                  ).format(DateTime(y, m, d));

                                  final displayName =
                                      (usersMap[r.workerId]?.isNotEmpty == true)
                                          ? usersMap[r.workerId]!
                                          : '${r.workerId}${r.workerId.length > 6 ? ' (${r.workerId.substring(0, 6)}…)' : ''}';

                                  return ListTile(
                                    leading: CircleAvatar(
                                      child: Text(dateStr.substring(8, 10)),
                                    ),
                                    title: Text('$dateStr — $displayName'),
                                    subtitle: Text('جلسات: ${r.sessionsCount}'),
                                    trailing: Text(
                                      TimeUtils.formatHmFromSeconds(
                                        r.effectiveSeconds,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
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
}
