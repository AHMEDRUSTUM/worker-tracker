import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../../presentation/providers/presence_providers.dart';
import '../../presentation/providers/data_watch_providers.dart'; // approvedWorkersUsersProvider
import '../../domain/entities/presence.dart';

class AdminWorkersMap extends ConsumerStatefulWidget {
  final double height;
  final Duration window;

  const AdminWorkersMap({
    super.key,
    this.height = 280,
    this.window = const Duration(minutes: 10),
  });

  @override
  ConsumerState<AdminWorkersMap> createState() => _AdminWorkersMapState();
}

class _AdminWorkersMapState extends ConsumerState<AdminWorkersMap> {
  GoogleMapController? _map;

  LatLngBounds? _boundsOf(Iterable<LatLng> pts) {
    if (pts.isEmpty) return null;
    double? minLat, maxLat, minLng, maxLng;
    for (final p in pts) {
      minLat = (minLat == null) ? p.latitude : math.min(minLat, p.latitude);
      maxLat = (maxLat == null) ? p.latitude : math.max(maxLat, p.latitude);
      minLng = (minLng == null) ? p.longitude : math.min(minLng, p.longitude);
      maxLng = (maxLng == null) ? p.longitude : math.max(maxLng, p.longitude);
    }
    return LatLngBounds(
      southwest: LatLng(minLat!, minLng!),
      northeast: LatLng(maxLat!, maxLng!),
    );
  }

  Future<void> _fitToMarkers(Set<Marker> markers) async {
    if (_map == null || markers.isEmpty) return;
    final b = _boundsOf(markers.map((m) => m.position));
    if (b == null) return;
    await _map!.animateCamera(CameraUpdate.newLatLngBounds(b, 60));
  }


// تقبل تاريخًا قابلًا لـ null وتعيد نصًا مناسبًا
String _formatLastSeen(DateTime? dt) {
  if (dt == null) return 'غير متوفر';
  final now = DateTime.now();
  final diff = now.difference(dt);

  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return '${diff.inMinutes} دقيقة مضت';
  if (diff.inHours   < 24) return '${diff.inHours} ساعة مضت';
  return DateFormat('yyyy-MM-dd HH:mm').format(dt);
}


  Set<Marker> _buildMarkers(
    List<PresenceDoc> items,
    Map<String, String> nameByUid,
  ) {
    return items.map((p) {
      final name = (nameByUid[p.workerId]?.trim().isEmpty ?? true)
          ? p.workerId
          : nameByUid[p.workerId]!;
      return Marker(
        markerId: MarkerId(p.workerId),
        position: LatLng(p.lat, p.lng),
        infoWindow: InfoWindow(
          title: name,
          snippet: 'آخر ظهور: ${_formatLastSeen(p.lastSeenAt)}',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      );
    }).toSet();
  }

  @override
  Widget build(BuildContext context) {
    final presenceA = ref.watch(presenceStreamProvider(widget.window));
    final usersA = ref.watch(approvedWorkersUsersProvider);

    return SizedBox(
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: presenceA.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('تعذّر تحميل الخريطة: $e')),
          data: (items) {
            final names = <String, String>{};
            usersA.maybeWhen(
              data: (users) {
                for (final u in users) {
                  final full = '${u.firstName} ${u.lastName}'.trim();
                  names[u.uid] = full.isEmpty ? u.uid : full;
                }
              },
              orElse: () {},
            );

            final markers = _buildMarkers(items, names);
            final initial = items.isNotEmpty
                ? LatLng(items.first.lat, items.first.lng)
                : const LatLng(24.7136, 46.6753); // مركز افتراضي

            return GoogleMap(
              initialCameraPosition: CameraPosition(target: initial, zoom: 12),
              onMapCreated: (c) async {
                _map = c;
                await Future.delayed(const Duration(milliseconds: 200));
                await _fitToMarkers(markers);
              },
              markers: markers,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: false,
              mapToolbarEnabled: false,
            );
          },
        ),
      ),
    );
  }
}
