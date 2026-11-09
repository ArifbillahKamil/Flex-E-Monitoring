import '../domain/trip.dart';

class DemoTripRepository implements TripRepository {
  @override
  List<Trip> initialTrips(DateTime now) => [
    Trip(
      id: 'demo-trip-1',
      uid: 'demo-technician',
      technicianName: 'Andreas Nababan',
      deviceId: 'flexe-01',
      startedAt: now.subtract(const Duration(days: 1, hours: 2)),
      endedAt: now.subtract(const Duration(days: 1)),
      distanceKm: 24.8,
      energyOutWh: 905.2,
      socStartPercent: 96,
      socEndPercent: 45,
    ),
    Trip(
      id: 'demo-trip-2',
      uid: 'demo-rama',
      technicianName: 'Rama Maulana',
      deviceId: 'flexe-02',
      startedAt: now.subtract(const Duration(days: 1, hours: 4)),
      endedAt: now.subtract(const Duration(days: 1, hours: 1)),
      distanceKm: 31.2,
      energyOutWh: 1138.8,
      socStartPercent: 98,
      socEndPercent: 33,
    ),
    Trip(
      id: 'demo-trip-3',
      uid: 'demo-technician',
      technicianName: 'Andreas Nababan',
      deviceId: 'flexe-04',
      startedAt: now.subtract(const Duration(days: 2, hours: 2)),
      endedAt: now.subtract(const Duration(days: 2)),
      distanceKm: 18.5,
      energyOutWh: 675.25,
      socStartPercent: 91,
      socEndPercent: 53,
    ),
  ];
}
