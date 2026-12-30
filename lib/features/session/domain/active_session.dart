class ActiveSession {
  const ActiveSession({
    required this.uid,
    required this.deviceId,
    required this.startedAt,
    required this.startBatteryWh,
    required this.startSoc,
  });

  final String uid;
  final String deviceId;
  final DateTime startedAt;
  final double startBatteryWh;
  final double startSoc;
}
