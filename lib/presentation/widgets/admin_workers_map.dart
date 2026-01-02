import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../providers/data_watch_providers.dart';

class AdminWorkersMap extends ConsumerStatefulWidget {
  final double height;
  const AdminWorkersMap({super.key, required this.height});

  @override
  ConsumerState<AdminWorkersMap> createState() => _AdminWorkersMapState();
}

class _AdminWorkersMapState extends ConsumerState<AdminWorkersMap> {
  final Completer<GoogleMapController> _controller = Completer();

  @override
  Widget build(BuildContext context) {
    // 1. مراقبة بيانات الحضور (المواقع الحية)
    final presenceAsync = ref.watch(presenceStreamProvider);
    // 2. مراقبة بيانات المستخدمين (للحصول على قائمة العمال الكاملة)
    final usersAsync = ref.watch(approvedWorkersUsersProvider);

    return SizedBox(
      height: widget.height,
      child: presenceAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في الخريطة: $e')),
        data: (presenceList) {
          return usersAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox(),
            data: (users) {
              // --- منطق الدمج ---
              
              // 1. تحويل بيانات الحضور إلى خريطة لسهولة الوصول (WorkerId -> Data)
              final Map<String, Map<String, dynamic>> presenceMap = {
                for (final p in presenceList) 
                  if (p['workerId'] != null) p['workerId']: p
              };

              final Set<Marker> markers = {};

              // 2. المرور على *جميع* العمال المسجلين
              for (final user in users) {
                final String workerId = user.uid;
                final String name = '${user.firstName} ${user.lastName}';
                
                // هل للعامل سجل حضور؟
                final presenceData = presenceMap[workerId];

                LatLng position;
                String snippet;
                double hue;

                if (presenceData != null) {
                  // الحالة A: العامل لديه سجل موقع حديث
                  final double lat = presenceData['lat'] ?? 0.0;
                  final double lng = presenceData['lng'] ?? 0.0;
                  final String status = presenceData['status'] ?? 'offline';
                  
                  // نتجاوز الإحداثيات الصفرية
                  if (lat == 0.0 && lng == 0.0) continue;

                  position = LatLng(lat, lng);
                  
                  if (status == 'running') {
                    hue = BitmapDescriptor.hueGreen; // يعمل الآن
                    snippet = '🟢 نشط حالياً';
                  } else {
                    hue = BitmapDescriptor.hueRed; // متوقف (آخر موقع)
                    snippet = '🔴 آخر ظهور (غير نشط)';
                  }
                } else {
                  // الحالة B: العامل ليس لديه سجل حضور (جديد أو لم يفتح التطبيق)
                  // هنا يمكنك إما تجاهله، أو عرض "موقع العمل" المخصص له إذا كنت تملك تلك المعلومة
                  // للتبسيط، سنتجاهل من ليس لديهم أي إحداثيات مسجلة لتجنب وضع دبابيس في المحيط (0,0)
                  continue; 
                }

                markers.add(
                  Marker(
                    markerId: MarkerId(workerId),
                    position: position,
                    icon: BitmapDescriptor.defaultMarkerWithHue(hue),
                    infoWindow: InfoWindow(
                      title: name,
                      snippet: snippet,
                    ),
                  ),
                );
              }

              // 3. عرض الخريطة
              return GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(39.9334, 32.8597), // أنقرة (موقع افتراضي)
                  zoom: 5,
                ),
                markers: markers,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: true,
                onMapCreated: (controller) {
                  if (!_controller.isCompleted) {
                    _controller.complete(controller);
                  }
                  // عمل Zoom ليشمل جميع العمال الموجودين
                  if (markers.isNotEmpty) {
                    Future.delayed(const Duration(milliseconds: 500), () {
                       _zoomToFit(controller, markers);
                    });
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  void _zoomToFit(GoogleMapController controller, Set<Marker> markers) {
    if (markers.isEmpty) return;
    
    double minLat = markers.first.position.latitude;
    double maxLat = markers.first.position.latitude;
    double minLng = markers.first.position.longitude;
    double maxLng = markers.first.position.longitude;

    for (final m in markers) {
      if (m.position.latitude < minLat) minLat = m.position.latitude;
      if (m.position.latitude > maxLat) maxLat = m.position.latitude;
      if (m.position.longitude < minLng) minLng = m.position.longitude;
      if (m.position.longitude > maxLng) maxLng = m.position.longitude;
    }

    controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        60, // Padding
      ),
    );
  }
}