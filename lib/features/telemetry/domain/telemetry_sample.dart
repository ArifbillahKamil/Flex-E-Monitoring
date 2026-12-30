class EnergyReading {
  const EnergyReading({
    required this.voltageV,
    required this.currentA,
    required this.powerW,
    required this.energyWh,
  });

  final double voltageV;
  final double currentA;
  final double powerW;
  final double energyWh;
}

class TelemetrySample {
  const TelemetrySample({
    required this.deviceId,
    required this.measuredAt,
    required this.receivedAt,
    required this.timestampEstimated,
    required this.battery,
    required this.mppt,
  });

  final String deviceId;
  final DateTime measuredAt;
  final DateTime receivedAt;
  final bool timestampEstimated;
  final EnergyReading battery;
  final EnergyReading mppt;
}
