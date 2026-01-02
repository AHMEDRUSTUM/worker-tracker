import 'dart:math';
import '../../domain/entities/site.dart';

class GeoUtils {
  // مسافة هافرسين — بالمتر
  static double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
    const R = 6371000.0; // نصف قطر الأرض
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lng2 - lng1);
    final a = sin(dLat/2) * sin(dLat/2) +
              cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) *
              sin(dLon/2) * sin(dLon/2);
    final c = 2 * atan2(sqrt(a), sqrt(1-a));
    return R * c;
  }

  static bool isInside(double lat, double lng, Site s) {
    final d = distanceMeters(lat, lng, s.lat, s.lng);
    return d <= s.radiusMeters;
  }

  static double _deg2rad(double deg) => deg * pi / 180.0;
}
