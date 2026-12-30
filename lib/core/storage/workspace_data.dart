import '../../features/history/domain/trip.dart';
import '../../features/session/domain/active_session.dart';
import '../../features/telemetry/domain/solar_live_sample.dart';
import '../../shared/models/vehicle_snapshot.dart';

class WorkspaceData {
  const WorkspaceData({
    this.demoUid,
    this.activeSession,
    this.vehicles,
    this.trips = const [],
    this.sensorSamples = const [],
  });

  final String? demoUid;
  final ActiveSession? activeSession;
  final List<VehicleSnapshot>? vehicles;
  final List<Trip> trips;
  final List<SolarLiveSample> sensorSamples;

  WorkspaceData copyWith({
    String? demoUid,
    bool clearLogin = false,
    ActiveSession? activeSession,
    bool clearSession = false,
    List<VehicleSnapshot>? vehicles,
    List<Trip>? trips,
    List<SolarLiveSample>? sensorSamples,
  }) => WorkspaceData(
    demoUid: clearLogin ? null : demoUid ?? this.demoUid,
    activeSession: clearSession ? null : activeSession ?? this.activeSession,
    vehicles: vehicles == null ? this.vehicles : List.unmodifiable(vehicles),
    trips: trips == null ? this.trips : List.unmodifiable(trips),
    sensorSamples: sensorSamples == null
        ? this.sensorSamples
        : List.unmodifiable(sensorSamples),
  );
}
