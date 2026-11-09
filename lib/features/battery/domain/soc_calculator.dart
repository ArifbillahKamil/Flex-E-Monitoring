import '../../management/domain/monitor_config.dart';

class SocCalculator {
  const SocCalculator();
  double fromEnergy({
    required double batteryWh,
    required double mpptWh,
    required MonitorConfig config,
  }) {
    final usedWh = batteryWh - config.mpptConversionFactor * mpptWh;
    return (100 * (1 - usedWh / config.usableCapacityWh))
        .clamp(0, 100)
        .toDouble();
  }
}
