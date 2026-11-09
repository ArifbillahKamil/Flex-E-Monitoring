class Trip {
  const Trip({
    required this.id,
    required this.uid,
    required this.technicianName,
    required this.deviceId,
    required this.startedAt,
    required this.endedAt,
    required this.distanceKm,
    required this.energyOutWh,
    required this.socStartPercent,
    required this.socEndPercent,
  });
  final String id;
  final String uid;
  final String technicianName;
  final String deviceId;
  final DateTime startedAt;
  final DateTime endedAt;
  final double distanceKm;
  final double energyOutWh;
  final double socStartPercent;
  final double socEndPercent;
}

abstract interface class TripRepository {
  List<Trip> initialTrips(DateTime now);
}
