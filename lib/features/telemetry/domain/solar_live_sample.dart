import '../../../core/time/epoch.dart';
import 'telemetry_sample.dart';

/// The latest snapshot from the two-sensor firmware at `/solar/live`.
class SolarLiveSample {
  const SolarLiveSample({
    required this.timestamp,
    required this.panel,
    required this.battery,
  });

  final DateTime timestamp;

  /// Measured upstream of the MPPT. This is energy leaving the panel.
  final EnergyReading? panel;

  /// The firmware's battery-side channel. Its measurement point depends on
  /// whether the sensor is connected to the bench setup or the vehicle.
  final EnergyReading? battery;

  static SolarLiveSample? parse(Object? raw) {
    if (raw is! Map<Object?, Object?>) return null;
    final timestamp = raw['timestamp'];
    final panel = _parseSensor(raw['panel']);
    final battery = _parseSensor(raw['baterai']);
    if (timestamp is! num ||
        !timestamp.isFinite ||
        timestamp < 1000000000000 ||
        timestamp > 8640000000000000 ||
        timestamp != timestamp.toInt() ||
        panel == null ||
        battery == null) {
      return null;
    }

    return SolarLiveSample(
      timestamp: fromEpochMilliseconds(timestamp.toInt()),
      panel: panel.reading,
      battery: battery.reading,
    );
  }

  // A failed sensor is a valid status distinct from a malformed payload.
  static ({EnergyReading? reading})? _parseSensor(Object? raw) {
    if (raw is! Map<Object?, Object?>) return null;
    if (raw['ok'] == false) return (reading: null);
    if (raw['ok'] != true) return null;

    final voltage = _measurement(raw['tegangan']);
    final current = _measurement(raw['arus']);
    final power = _measurement(raw['daya']);
    final energy = _measurement(raw['energi']);
    if (voltage == null || current == null || power == null || energy == null) {
      return null;
    }
    return (
      reading: EnergyReading(
        voltageV: voltage,
        currentA: current,
        powerW: power,
        energyWh: energy,
      ),
    );
  }

  static double? _measurement(Object? raw) =>
      raw is num && raw.isFinite && raw >= 0 ? raw.toDouble() : null;
}
