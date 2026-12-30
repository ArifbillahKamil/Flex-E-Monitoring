import '../../../core/time/epoch.dart';
import 'telemetry_sample.dart';

class TelemetryValidator {
  const TelemetryValidator();

  TelemetrySample? parse(Object? raw, {required String deviceId}) {
    if (raw is! Map<Object?, Object?> || raw['device_id'] != deviceId) {
      return null;
    }
    final receivedMs = _epoch(raw['received_at'], 8640000000000000 - 300000);
    final battery = _reading(raw['battery'], 'p_out', 100, 10000);
    final mppt = _reading(raw['mppt'], 'p_in', 50, 500);
    if (receivedMs == null || battery == null || mppt == null) return null;

    final receivedAt = fromEpochMilliseconds(receivedMs);
    final seconds = _epoch(raw['ts'], 8640000000000);
    final measuredAt = seconds == null ? null : fromEpochSeconds(seconds);
    final estimated =
        measuredAt == null ||
        measuredAt.isAfter(receivedAt.add(const Duration(minutes: 5)));
    return TelemetrySample(
      deviceId: deviceId,
      measuredAt: estimated ? receivedAt : measuredAt,
      receivedAt: receivedAt,
      timestampEstimated: estimated,
      battery: battery,
      mppt: mppt,
    );
  }

  int? _epoch(Object? value, int max) {
    if (value is! num || !value.isFinite || value <= 0 || value > max) {
      return null;
    }
    return value == value.toInt() ? value.toInt() : null;
  }

  EnergyReading? _reading(
    Object? raw,
    String powerKey,
    double maxCurrent,
    double maxPower,
  ) {
    if (raw is! Map<Object?, Object?>) return null;
    final voltage = _bounded(raw['v'], 100);
    final current = _bounded(raw['a'], maxCurrent);
    final power = _bounded(raw[powerKey], maxPower);
    final energy = _bounded(raw['wh'], double.infinity);
    if (voltage == null || current == null || power == null || energy == null) {
      return null;
    }
    return EnergyReading(
      voltageV: voltage,
      currentA: current,
      powerW: power,
      energyWh: energy,
    );
  }

  double? _bounded(Object? value, double max) =>
      value is num && value.isFinite && value >= 0 && value <= max
      ? value.toDouble()
      : null;
}
