import 'dart:convert';

import '../../features/history/domain/trip.dart';
import '../../features/session/domain/active_session.dart';
import '../../features/telemetry/domain/solar_live_sample.dart';
import '../../features/telemetry/domain/telemetry_sample.dart';
import '../../shared/models/vehicle_snapshot.dart';
import '../time/epoch.dart';
import 'workspace_data.dart';

typedef _Json = Map<String, Object?>;

String encodeWorkspace(WorkspaceData data) => jsonEncode({
  'version': 1,
  'demoUid': data.demoUid,
  'vehicles': data.vehicles?.map(_encodeVehicle).toList(),
  'trips': data.trips.map(_encodeTrip).toList(),
  'sensorSamples': data.sensorSamples.map(_encodeSolar).toList(),
  if (data.activeSession case final session?)
    'activeSession': {
      'uid': session.uid,
      'deviceId': session.deviceId,
      'startedAt': session.startedAt.millisecondsSinceEpoch,
      'startBatteryWh': session.startBatteryWh,
      'startSoc': session.startSoc,
    },
});

WorkspaceData decodeWorkspace(String source) {
  try {
    final data = jsonDecode(source) as _Json;
    if (data['version'] != 1) throw const FormatException();
    final session = data['activeSession'] as _Json?;
    final vehicles = data['vehicles'] as List<Object?>?;
    return const WorkspaceData().copyWith(
      demoUid: data['demoUid'] as String?,
      activeSession: session == null
          ? null
          : ActiveSession(
              uid: session['uid'] as String,
              deviceId: session['deviceId'] as String,
              startedAt: _readTime(session, 'startedAt'),
              startBatteryWh: _number(session, 'startBatteryWh'),
              startSoc: _number(session, 'startSoc'),
            ),
      vehicles: vehicles?.map((item) => _decodeVehicle(item as _Json)).toList(),
      trips: (data['trips'] as List<Object?>)
          .map((item) => _decodeTrip(item as _Json))
          .toList(),
      sensorSamples: (data['sensorSamples'] as List<Object?>).map((item) {
        final sample = SolarLiveSample.parse(item);
        if (sample == null) throw const FormatException();
        return sample;
      }).toList(),
    );
  } on TypeError {
    throw const FormatException('Invalid local workspace');
  } on ArgumentError {
    throw const FormatException('Invalid local workspace');
  }
}

DateTime _readTime(_Json data, String key) =>
    fromEpochMilliseconds(data[key] as int).toLocal();

double _number(_Json data, String key) => (data[key] as num).toDouble();

_Json _encodeVehicle(VehicleSnapshot vehicle) => {
  'id': vehicle.deviceId,
  'name': vehicle.name,
  'technicianUid': vehicle.technicianUid,
  'technicianName': vehicle.technicianName,
  'voltageV': vehicle.voltageV,
  'currentA': vehicle.currentA,
  'batteryWh': vehicle.batteryWh,
  'mpptWh': vehicle.mpptWh,
  'mpptVoltageV': vehicle.mpptVoltageV,
  'mpptCurrentA': vehicle.mpptCurrentA,
  'batteryPowerW': vehicle.batteryPowerW,
  'mpptPowerW': vehicle.mpptPowerW,
  'speedKmh': vehicle.speedKmh,
  'distanceKm': vehicle.distanceKm,
  'latitude': vehicle.latitude,
  'longitude': vehicle.longitude,
  'lastSeen': vehicle.lastSeen.millisecondsSinceEpoch,
  'locationAt': vehicle.locationAt.millisecondsSinceEpoch,
  'isCritical': vehicle.isCritical,
};

VehicleSnapshot _decodeVehicle(_Json data) => VehicleSnapshot(
  deviceId: data['id'] as String,
  name: data['name'] as String,
  technicianUid: data['technicianUid'] as String?,
  technicianName: data['technicianName'] as String?,
  voltageV: _number(data, 'voltageV'),
  currentA: _number(data, 'currentA'),
  batteryWh: _number(data, 'batteryWh'),
  mpptWh: _number(data, 'mpptWh'),
  mpptVoltageV: _number(data, 'mpptVoltageV'),
  mpptCurrentA: _number(data, 'mpptCurrentA'),
  batteryPowerW: (data['batteryPowerW'] as num?)?.toDouble(),
  mpptPowerW: (data['mpptPowerW'] as num?)?.toDouble(),
  speedKmh: _number(data, 'speedKmh'),
  distanceKm: _number(data, 'distanceKm'),
  latitude: _number(data, 'latitude'),
  longitude: _number(data, 'longitude'),
  lastSeen: _readTime(data, 'lastSeen'),
  locationAt: _readTime(data, 'locationAt'),
  isCritical: data['isCritical'] as bool,
);

_Json _encodeTrip(Trip trip) => {
  'id': trip.id,
  'uid': trip.uid,
  'technicianName': trip.technicianName,
  'deviceId': trip.deviceId,
  'startedAt': trip.startedAt.millisecondsSinceEpoch,
  'endedAt': trip.endedAt.millisecondsSinceEpoch,
  'distanceKm': trip.distanceKm,
  'energyOutWh': trip.energyOutWh,
  'socStartPercent': trip.socStartPercent,
  'socEndPercent': trip.socEndPercent,
};

Trip _decodeTrip(_Json data) => Trip(
  id: data['id'] as String,
  uid: data['uid'] as String,
  technicianName: data['technicianName'] as String,
  deviceId: data['deviceId'] as String,
  startedAt: _readTime(data, 'startedAt'),
  endedAt: _readTime(data, 'endedAt'),
  distanceKm: _number(data, 'distanceKm'),
  energyOutWh: _number(data, 'energyOutWh'),
  socStartPercent: _number(data, 'socStartPercent'),
  socEndPercent: _number(data, 'socEndPercent'),
);

_Json _encodeSolar(SolarLiveSample sample) => {
  'timestamp': sample.timestamp.millisecondsSinceEpoch,
  'panel': _encodeSensor(sample.panel),
  'baterai': _encodeSensor(sample.battery),
};

_Json _encodeSensor(EnergyReading? reading) => {
  'ok': reading != null,
  if (reading != null) ...{
    'tegangan': reading.voltageV,
    'arus': reading.currentA,
    'daya': reading.powerW,
    'energi': reading.energyWh,
  },
};
