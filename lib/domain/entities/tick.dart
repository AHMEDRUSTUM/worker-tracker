class Tick {
  final String id;
  final String sessionId;
  final double lat;
  final double lng;
  final double? accuracy;
  final double? speed;
  final DateTime at;
  final bool inside;

  const Tick({
    required this.id,
    required this.sessionId,
    required this.lat,
    required this.lng,
    this.accuracy,
    this.speed,
    required this.at,
    required this.inside,
  });
}
