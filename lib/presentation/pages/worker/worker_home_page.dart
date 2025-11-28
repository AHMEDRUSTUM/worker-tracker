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
  Future<void> _handleGeofence({
    required TrackingController ctrl,
    required TrackingState tracking,
  }) async {
    final inside = _isInside(_pos);

    await _updatePresence(
      status:
          tracking.running ? 'running' : (tracking.paused ? 'paused' : 'idle'),
      sessionId: tracking.sessionId,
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
    void _centerOn(LatLng p) => _map?.animateCamera(CameraUpdate.newLatLngZoom(p, 16));

    Future<void> _onMapTap(LatLng p) async {
      setState(() => _pos = p);
      widget.onPositionChanged(p);
      await _handleGeofence(
        ctrl: controller,
        tracking: ref.read(provider),
      );
    }

    Future<void> _onDragEnd(LatLng p) async {
      setState(() => _pos = p);
      widget.onPositionChanged(p);
      await _handleGeofence(
        ctrl: controller,
        tracking: ref.read(provider),
      );
    }

    Future<void> _onStart() async {
      if (!inside) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ابدأ من داخل نطاق الموقع')),
        );
        return;
      }
      await controller.start();
      final sid = ref.read(provider).sessionId;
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
      final latest = ref.read(provider);
      await _updatePresence(status: 'running', sessionId: latest.sessionId);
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

    final workerName =
        '${widget.worker.firstName} ${widget.worker.lastName}'.trim().replaceAll(RegExp(r"\s+"), ' ');
    final jobTitle = widget.worker.jobTitle.isEmpty
        ? 'فريق العمليات الميدانية'
        : widget.worker.jobTitle;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              workerName.isEmpty ? 'العامل الميداني' : workerName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              jobTitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.blueGrey.shade500,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        leading: Padding(
          padding: const EdgeInsets.all(10),
          child: CircleAvatar(
            backgroundColor: Colors.blueGrey.shade50,
            child: Icon(Icons.engineering, color: const Color.fromARGB(255, 69, 90, 100)),
          ),
        ),
        actions: [
          _AppBarMiniButton(
            tooltip: 'مهامي',
            icon: Icons.assignment_turned_in,
            color: const Color.fromARGB(255, 69, 90, 100),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkerTasksPage()),
              );
            },
          ),
          _AppBarMiniButton(
            tooltip: 'جلساتي',
            icon: Icons.history,
            color: Colors.teal,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WorkerSessionsPage()),
              );
            },
          ),
          _AppBarMiniButton(
            tooltip: 'تسجيل الخروج',
            icon: Icons.logout,
            color: Colors.redAccent,
            onTap: () async =>
                ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WorkerStatusCard(
                worker: widget.worker,
                site: widget.site,
                inside: inside,
                statusKey: statusKey,
                tracking: tracking,
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: SizedBox(
                    height: 280,
                    child: Stack(
                      children: [
                        GoogleMap(
                          initialCameraPosition:
                              CameraPosition(target: _pos, zoom: 15),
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
                                inside
                                    ? BitmapDescriptor.hueGreen
                                    : BitmapDescriptor.hueRed,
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
                        Positioned(
                          top: 16,
                          left: 16,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.92),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.withOpacity(.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.place_rounded,
                                    color: Colors.teal,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.site.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '(${widget.site.lat.toStringAsFixed(4)}, ${widget.site.lng.toStringAsFixed(4)}) • ${widget.site.radiusMeters.toInt()}م',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 18,
                          left: 18,
                          child: Column(
                            children: [
                              _MapFabButton(
                                icon: Icons.center_focus_strong,
                                onTap: () => _centerOn(siteCenter),
                              ),
                              const SizedBox(height: 12),
                              _MapFabButton(
                                icon: Icons.my_location,
                                onTap: () => _centerOn(_pos),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _SessionCard(
                workerName: workerName.isEmpty
                    ? 'العامل الميداني'
                    : workerName,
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
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _WorkerActionCard(
                      title: 'قائمة المهام',
                      subtitle: 'استعرض المهام الموكلة إليك',
                      icon: Icons.check_circle_outline,
                      color: Colors.indigo,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WorkerTasksPage(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _WorkerActionCard(
                      title: 'سجل الجلسات',
                      subtitle: 'تابع حضورك اليومي',
                      icon: Icons.history,
                      color: Colors.teal,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WorkerSessionsPage(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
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
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isRunning ? Icons.timelapse : Icons.timer_outlined,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        siteName,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blueGrey.shade400,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isRunning ? Icons.av_timer : Icons.timer_off,
                        size: 16,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 6),
                      DefaultTextStyle(
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        child: time,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canStart ? onStart : null,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('بدء'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isRunning ? onEnd : null,
                    icon: const Icon(Icons.stop_circle),
                    label: const Text('إنهاء'),
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.error,
                      foregroundColor: cs.onError,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isPaused ? onResume : null,
                    icon: const Icon(Icons.play_circle_fill),
                    label: const Text('استئناف'),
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

class _WorkerStatusCard extends StatelessWidget {
  final Worker worker;
  final Site site;
  final bool inside;
  final String statusKey;
  final TrackingState tracking;

  const _WorkerStatusCard({
    required this.worker,
    required this.site,
    required this.inside,
    required this.statusKey,
    required this.tracking,
  });

  @override
  Widget build(BuildContext context) {
    final headline = () {
      if (tracking.sessionId == null) {
        return inside ? 'جاهز لبدء العمل' : 'خارج نطاق الموقع';
      }
      if (tracking.running) return 'جلسة نشطة';
      if (tracking.paused) return 'الجلسة متوقفة مؤقتًا';
      return 'جلسة منتهية';
    }();

    final description = () {
      if (tracking.sessionId == null) {
        return inside
            ? 'ابدأ الجلسة عند جاهزيتك ليبدأ احتساب وقت العمل.'
            : 'ادخل إلى نطاق الموقع لتتمكن من بدء الجلسة.';
      }
      if (tracking.running) {
        return 'يتم احتساب وقت العمل الآن، التزم بالبقاء داخل حدود الموقع.';
      }
      if (tracking.paused) {
        return 'عُد إلى نطاق الموقع ثم اضغط استئناف لمتابعة العدّ.';
      }
      return 'يمكنك بدء جلسة جديدة فور استعدادك.';
    }();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.place_outlined, color: Colors.teal),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        site.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusBadge(label: statusKey),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  headline,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: inside ? Colors.teal.shade700 : Colors.orange.shade700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Colors.blueGrey.shade500,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _InfoChip(
                      icon: Icons.badge_outlined,
                      label: worker.jobTitle.isEmpty
                          ? 'عامل ميداني'
                          : worker.jobTitle,
                    ),
                    _InfoChip(
                      icon: Icons.radar,
                      label: '${site.radiusMeters.toInt()}م نطاق الأمان',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkerActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _WorkerActionCard({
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
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 18),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey.shade500,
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

class _AppBarMiniButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AppBarMiniButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: color.withOpacity(.12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, color: color, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapFabButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapFabButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Center(
            child: Icon(
              icon,
              color: Colors.blueGrey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blueGrey.withOpacity(.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.blueGrey.shade600),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.blueGrey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
