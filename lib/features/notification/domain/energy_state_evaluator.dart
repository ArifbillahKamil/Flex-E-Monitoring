import '../../management/domain/monitor_config.dart';

class EnergyStateEvaluator {
  const EnergyStateEvaluator();
  bool evaluate({
    required bool wasCritical,
    required double socPercent,
    required double rangeKm,
    required bool isStale,
    required MonitorConfig config,
  }) {
    if (isStale) return wasCritical;
    if (wasCritical) {
      return !(socPercent >= config.recoverSocPercent &&
          rangeKm >= config.recoverRangeKm);
    }
    return socPercent <= config.criticalSocPercent ||
        rangeKm <= config.criticalRangeKm;
  }
}
