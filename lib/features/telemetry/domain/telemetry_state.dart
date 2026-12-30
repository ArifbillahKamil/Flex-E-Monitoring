import 'telemetry_sample.dart';
import 'telemetry_validator.dart';

enum EnergyCycle { unknown, resetAtFull, resetNotAtFull }

class TelemetryState {
  const TelemetryState({
    this.sample,
    this.invalidCount = 0,
    this.cycle = EnergyCycle.unknown,
  });

  final TelemetrySample? sample;
  final int invalidCount;
  final EnergyCycle cycle;

  bool get hasInvalidData => invalidCount > 3;

  bool isOffline(DateTime now, Duration timeout) =>
      sample == null || now.difference(sample!.receivedAt) > timeout;

  bool isStale(DateTime now, Duration timeout) =>
      isOffline(now, timeout) || now.difference(sample!.measuredAt) > timeout;

  TelemetryState accept(
    Object? raw, {
    required String deviceId,
    double fullResetVoltage = 83,
  }) {
    // A missing latest node can occur before the first transmission.
    if (raw == null) return this;
    final reading = const TelemetryValidator().parse(raw, deviceId: deviceId);
    if (reading == null) {
      return TelemetryState(
        sample: sample,
        invalidCount: invalidCount + 1,
        cycle: cycle,
      );
    }
    final previous = sample;
    if (previous != null && !reading.measuredAt.isAfter(previous.measuredAt)) {
      return invalidCount == 0
          ? this
          : TelemetryState(sample: previous, cycle: cycle);
    }
    final reset =
        previous != null &&
        reading.battery.energyWh < previous.battery.energyWh;
    return TelemetryState(
      sample: reading,
      cycle: !reset
          ? cycle
          : reading.battery.voltageV < fullResetVoltage
          ? EnergyCycle.resetNotAtFull
          : EnergyCycle.resetAtFull,
    );
  }
}
