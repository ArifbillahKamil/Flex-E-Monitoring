class MonitorConfig {
  const MonitorConfig({
    this.usableCapacityWh = 1728,
    this.mpptConversionFactor = 0.85,
    this.fallbackWhPerKm = 36.5,
    this.criticalSocPercent = 20,
    this.criticalRangeKm = 10,
    this.recoverSocPercent = 25,
    this.recoverRangeKm = 12,
    this.offlineSeconds = 30,
  });
  final double usableCapacityWh;
  final double mpptConversionFactor;
  final double fallbackWhPerKm;
  final double criticalSocPercent;
  final double criticalRangeKm;
  final double recoverSocPercent;
  final double recoverRangeKm;
  final int offlineSeconds;
}
