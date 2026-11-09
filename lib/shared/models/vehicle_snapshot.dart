enum UnitStatus { critical, offline, active, idle }

class VehicleSnapshot {
  const VehicleSnapshot({
    required this.deviceId,
    required this.name,
    this.technicianUid,
    this.technicianName,
    required this.voltageV,
    required this.currentA,
    required this.batteryWh,
    required this.mpptWh,
    required this.mpptVoltageV,
    required this.mpptCurrentA,
    required this.speedKmh,
    required this.distanceKm,
    required this.latitude,
    required this.longitude,
    required this.lastSeen,
    required this.locationAt,
    this.isCritical = false,
  });
  final String deviceId;
  final String name;
  final String? technicianUid;
  final String? technicianName;
  final double voltageV;
  final double currentA;
  final double batteryWh;
  final double mpptWh;
  final double mpptVoltageV;
  final double mpptCurrentA;
  final double speedKmh;
  final double distanceKm;
  final double latitude;
  final double longitude;
  final DateTime lastSeen;
  final DateTime locationAt;
  final bool isCritical;

  VehicleSnapshot copyWith({
    String? technicianUid,
    String? technicianName,
    bool release = false,
    double? voltageV,
    double? currentA,
    double? batteryWh,
    double? speedKmh,
    double? distanceKm,
    DateTime? lastSeen,
    DateTime? locationAt,
    bool? isCritical,
  }) => VehicleSnapshot(
    deviceId: deviceId,
    name: name,
    technicianUid: release ? null : technicianUid ?? this.technicianUid,
    technicianName: release ? null : technicianName ?? this.technicianName,
    voltageV: voltageV ?? this.voltageV,
    currentA: currentA ?? this.currentA,
    batteryWh: batteryWh ?? this.batteryWh,
    mpptWh: mpptWh,
    mpptVoltageV: mpptVoltageV,
    mpptCurrentA: mpptCurrentA,
    speedKmh: speedKmh ?? this.speedKmh,
    distanceKm: distanceKm ?? this.distanceKm,
    latitude: latitude,
    longitude: longitude,
    lastSeen: lastSeen ?? this.lastSeen,
    locationAt: locationAt ?? this.locationAt,
    isCritical: isCritical ?? this.isCritical,
  );
}
