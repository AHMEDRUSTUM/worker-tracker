import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:worker_tracker/domain/repositories/presence_repository.dart';
import 'package:worker_tracker/presentation/providers/presence_providers.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/geo_utils.dart';
import '../../../core/theme/map_styles.dart';

import '../../providers/fake_auth_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/tracking_controller.dart';
import '../../providers/data_watch_providers.dart';

import '../../../domain/entities/user_doc.dart';
import '../../../domain/entities/worker.dart';
import '../../../domain/entities/site.dart';
import '../../../domain/entities/session.dart';

import '../../widgets/live_timer.dart';
import '../../widgets/status_badge.dart';
import 'sessions_page.dart';
import 'worker_tasks_page.dart';

/// حزمة بيانات مجمعة للعامل
class WorkerBundle {
  final UserDoc user;
  final Worker worker;
  final Site site;
  WorkerBundle({required this.user, required this.worker, required this.site});
}

class WorkerHomePage extends ConsumerStatefulWidget {
  const WorkerHomePage({super.key});

  @override
  ConsumerState<WorkerHomePage> createState() => _WorkerHomePageState();
}

class _WorkerHomePageState extends ConsumerState<WorkerHomePage> {
  GoogleMapController? _map;
  late Future<WorkerBundle> _bundleFut;

  @override
  void initState() {
    super.initState();
    _bundleFut = _loadBundle(ref);
  }

  // ثبّت الربط: workerId=uid + موقع افتراضي + وثيقة عامل (قراءات فقط قدر الإمكان)
  Future<WorkerBundle> _loadBundle(WidgetRef ref) async {
    try {
      final appUser = ref.read(authControllerProvider);
      if (appUser == null) {
        throw 'لم يتم تسجيل الدخول.';
      }

      final usersRepo = ref.read(usersRepoProvider);
      final sitesRepo = ref.read(sitesRepoProvider);
      final workersRepo = ref.read(workersRepoProvider);

      // 1) users/{uid}
      var u = await usersRepo.getUser(appUser.uid);
      if (u == null) {
        // إنشاء وثيقة المستخدم كحدّ أدنى (مسموح للمستخدم)
        await FirebaseFirestore.instance.collection('users').doc(appUser.uid).set({
          'uid': appUser.uid,
          'email': appUser.email,
          'firstName': '',
          'lastName': '',
          'jobTitle': '',
          'role': 'worker',
          'status': 'approved', // أو 'pending' حسب تدفّقك
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        u = await usersRepo.getUser(appUser.uid);
        if (u == null) throw 'تعذّر إنشاء وثيقة المستخدم.';
      }

      // 2) ثبّت workerId = uid داخل users (مسموح للمستخدم)
      if (u.workerId == null || u.workerId!.isEmpty || u.workerId != u.uid) {
        await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
          'workerId': u.uid,
        }, SetOptions(merge: true));
        u = await usersRepo.getUser(u.uid) ?? u;
      }

      // 3) اقرأ worker (لا نكتب هنا لتفادي permission denied)
      Worker? w = await workersRepo.getWorker(u.uid);
      w ??= Worker(
        id: u.uid,
        firstName: u.firstName,
        lastName: u.lastName,
        jobTitle: u.jobTitle,
        siteId: AppConstants.defaultSiteId, // افتراضي
      );

      // 4) اقرأ الموقع؛ وإن لم يوجد، اسقط على موقع افتراضي من الثوابت (قراءة فقط)
      Site? site = await sitesRepo.getSite(w.siteId);
      site ??= Site(
        id: AppConstants.defaultSiteId,
        name: AppConstants.defaultSiteName,
        lat: AppConstants.defaultSiteLat,
        lng: AppConstants.defaultSiteLng,
        radiusMeters: AppConstants.defaultSiteRadius,
      );

      return WorkerBundle(user: u, worker: w, site: site);
    } catch (e, st) {
      debugPrint('loadBundle error: $e\n$st');
      throw 'فشل تحميل بيانات العامل/الموقع: $e';
    }
  }

  Future<void> _applyMapStyle(BuildContext context) async {
    if (_map == null) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    await _map!.setMapStyle(dark ? MapStyles.dark : MapStyles.light);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WorkerBundle>(
      future: _bundleFut,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Text(snap.error.toString(), textAlign: TextAlign.center),
            ),
          );
        }

        final bundle = snap.data!;
        final siteCenter = LatLng(bundle.site.lat, bundle.site.lng);
        final initialPos = siteCenter; // مباشرة على الموقع
        final args = TrackingArgs(
          workerId: bundle.user.uid,
          site: bundle.site,
          grace: const Duration(seconds: 10), // ← بدّلها لاحقًا لما تريد
        );

        return _WorkerView(
          site: bundle.site,
          worker: bundle.worker,
          initialPos: initialPos,
          args: args,
          onMapReady: (c) async {
            _map = c;
            await _applyMapStyle(context);
          },
          onPositionChanged: (_) {},
        );
      },
    );
  }
}

class _WorkerView extends ConsumerStatefulWidget {
  final Site site;
  final Worker worker;
  final LatLng initialPos;
  final void Function(GoogleMapController) onMapReady;
  final void Function(LatLng) onPositionChanged;
  final TrackingArgs args;

  const _WorkerView({
    super.key,
    required this.site,
    required this.worker,
    required this.initialPos,
    required this.onMapReady,
    required this.onPositionChanged,
    required this.args,
  });

  @override
  ConsumerState<_WorkerView> createState() => _WorkerViewState();
}

class _WorkerViewState extends ConsumerState<_WorkerView> {
  late LatLng _pos;
  GoogleMapController? _map;
  bool _warnedOutside = false;

  // presenceRepo يحتاج ref جاهز؛ نهيئه في initState
  late final PresenceRepository presenceRepo;

@override
void initState() {
  super.initState();
  _pos = widget.initialPos;
  presenceRepo = ref.read(presenceRepoProvider);
}


  Future<void> _applyMapStyle() async {
    if (_map == null) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    await _map!.setMapStyle(dark ? MapStyles.dark : MapStyles.light);
  }

  bool _isInside(LatLng p) => GeoUtils.isInside(p.latitude, p.longitude, widget.site);

  /// التعامل مع الدخول/الخروج من السياج الجغرافي + تحديث الـ presence
  Future<void> _handleGeofence(TrackingController ctrl) async {
    final inside = _isInside(_pos);

    // نقرأ الحالة الحالية من الكنترولر (StateNotifier غالبًا ي expose state)
    final state = ctrl.state;

    await _updatePresence(
      status: state.running ? 'running' : (state.paused ? 'paused' : 'idle'),
      sessionId: state.sessionId,
    );

    if (inside) {
      // رجع للداخل: ألغِ مهلة السماح فقط، ولا تستأنف تلقائياً
      ctrl.cancelGraceIfAny();
      if (_warnedOutside) {
        _warnedOutside = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أصبحت داخل نطاق الموقع — اضغط "استئناف" لمتابعة العدّ.')),
        );
      }
    } else {
      // خرج: تحذير مرة واحدة + بدء مهلة السماح
      if (!_warnedOutside) {
        _warnedOutside = true;
        final secs = widget.args.grace.inSeconds;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خرجت من نطاق الموقع — سيتم الإيقاف خلال $secs ثانية إذا لم تعد.')),
        );
      }
      ctrl.onOutsideFencePing();
    }
  }

  Future<void> _updatePresence({
    required String status,
    String? sessionId,
  }) async {
    await presenceRepo.upsert(
      workerId: widget.worker.id,
      lat: _pos.latitude,
      lng: _pos.longitude,
      status: status,
      sessionId: sessionId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = trackingControllerProvider(widget.args);
    final tracking = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    ref.listen(provider, (prev, next) {
      if ((prev?.paused ?? false) == false && next.paused == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تم إيقاف احتساب الوقت خارج النطاق. عُد إلى الداخل ثم اضغط "استئناف".',
            ),
          ),
        );
      }
    });

    // جلب الجلسات لإيجاد الجلسة الحالية
    final sessions = ref
        .watch(sessionsByWorkerProvider(widget.worker.id))
        .maybeWhen(data: (s) => s, orElse: () => const <Session>[]);

    final currentSession = tracking.sessionId == null
        ? null
        : sessions.cast<Session?>().firstWhere(
              (s) => s?.id == tracking.sessionId,
              orElse: () => null,
            );

    // تغذية المؤقّت الحي
    final baseSeconds = currentSession?.effectiveSeconds ?? 0;

    // ملاحظة: لو كانت لديك خاصية lastResumedAt في Session استخدمها هنا بدل startedAt
    final runningSince = tracking.lastResumedAt;

    final siteCenter = LatLng(widget.site.lat, widget.site.lng);
    final inside = _isInside(_pos);
    final cs = Theme.of(context).colorScheme;

    void _centerOn(LatLng p) => _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 16));

    Future<void> _onMapTap(LatLng p) async {
      setState(() => _pos = p);
      widget.onPositionChanged(p);
      await _handleGeofence(controller);
    }

    Future<void> _onDragEnd(LatLng p) async {
      setState(() => _pos = p);
      widget.onPositionChanged(p);
      await _handleGeofence(controller);
    }

    Future<void> _onStart() async {
      if (!inside) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ابدأ من داخل نطاق الموقع')),
        );
        return;
      }
      await controller.start();

      // بعد start، نقرأ sessionId الحالي من حالة الكنترولر
      final sid = controller.state.sessionId;
      await _updatePresence(status: 'running', sessionId: sid);
    }

    Future<void> _onResume() async {
      if (!_isInside(_pos)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أعد الدخول إلى نطاق الموقع قبل الاستئناف.')),
        );
        return;
      }
      await controller.resumeIfPaused();
      await _updatePresence(status: 'running', sessionId: tracking.sessionId);
    }

    Future<void> _onEnd() async {
      await controller.end();
      await _updatePresence(status: 'ended', sessionId: null);
    }

    // مفتاح الحالة للبادج
    String statusKey = 'info';
    if (tracking.sessionId == null) {
      statusKey = inside ? 'approved' : 'rejected';
    } else if (tracking.running) {
      statusKey = 'running';
    } else if (tracking.paused) {
      statusKey = 'paused';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'العامل: ${widget.worker.firstName} ${widget.worker.lastName}',
        ),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
            onPressed: () async =>
                ref.read(authControllerProvider.notifier).logout(),
          ),
          IconButton(
            tooltip: 'مهامي',
            icon: const Icon(Icons.checklist),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkerTasksPage()),
              );
            },
          ),
          IconButton(
            tooltip: 'جلساتي',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkerSessionsPage()),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // الخريطة
          Positioned.fill(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: _pos, zoom: 15),
              onMapCreated: (c) {
                _map = c;
                widget.onMapReady(c);
                _applyMapStyle();
              },
              onTap: _onMapTap,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              markers: {
                Marker(
                  markerId: const MarkerId('worker'),
                  position: _pos,
                  draggable: true,
                  onDragEnd: _onDragEnd,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    inside ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueRed,
                  ),
                ),
                Marker(
                  markerId: const MarkerId('site'),
                  position: siteCenter,
                  icon: BitmapDescriptor.defaultMarkerWithHue(
                    BitmapDescriptor.hueAzure,
                  ),
                ),
              },
              circles: {
                Circle(
                  circleId: const CircleId('site-radius'),
                  center: siteCenter,
                  radius: widget.site.radiusMeters,
                  strokeWidth: 2,
                  fillColor: const Color(0x2200AA88),
                  strokeColor: const Color(0xFF00AA88),
                ),
              },
            ),
          ),

          // أعلى: بادج الحالة + أزرار التمركز
          Positioned(
            top: 12,
            right: 12,
            left: 12,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.center,
                    child: StatusBadge(label: statusKey),
                  ),
                ),
                const SizedBox(width: 8),
                _RoundIconBtn(
                  icon: Icons.center_focus_strong,
                  onTap: () => _centerOn(siteCenter),
                ),
                const SizedBox(width: 8),
                _RoundIconBtn(
                  icon: Icons.my_location,
                  onTap: () => _centerOn(_pos),
                  
                ),
              ],
            ),
          ),

          // أسفل: بطاقة الجلسة + المؤقّت الحي + الأزرار
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: _SessionCard(
              workerName: '${widget.worker.firstName} ${widget.worker.lastName}',
              siteName: widget.site.name,
              time: LiveTimer(
                baseSeconds: baseSeconds,
                runningSince: runningSince,
                showSeconds: true,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              isRunning: tracking.running,
              isPaused: tracking.paused,
              canStart: tracking.sessionId == null,
              onStart: _onStart,
              onEnd: _onEnd,
              onResume: _onResume,
              color: cs.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Center(child: Icon(Icons.circle, size: 0)), // placeholder for ripple
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final String workerName;
  final String siteName;
  final Widget time;
  final bool isRunning;
  final bool isPaused;
  final bool canStart;
  final Future<void> Function() onStart;
  final Future<void> Function() onResume;
  final Future<void> Function() onEnd;
  final Color color;

  const _SessionCard({
    required this.workerName,
    required this.siteName,
    required this.time,
    required this.isRunning,
    required this.isPaused,
    required this.canStart,
    required this.onStart,
    required this.onResume,
    required this.onEnd,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          decoration: BoxDecoration(
            color: color.withOpacity(.85),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            workerName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            siteName,
                            style: TextStyle(color: cs.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary.withOpacity(.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isRunning ? Icons.timelapse : Icons.timer_off,
                            size: 16,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 6),
                          time,
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: canStart ? onStart : null,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('بدء'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: isRunning ? onEnd : null,
                        icon: const Icon(Icons.stop),
                        label: const Text('إنهاء'),
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.error,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: isPaused ? onResume : null,
                        icon: const Icon(Icons.play_circle),
                        label: const Text('استئناف'),
                      ),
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
