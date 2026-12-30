import 'package:flex_e_monitor/features/telemetry/domain/telemetry_state.dart';
import 'package:flex_e_monitor/features/telemetry/domain/telemetry_validator.dart';
import 'package:flutter_test/flutter_test.dart';

const deviceId = 'flexe-01';
final received = DateTime.utc(2026, 12, 6, 1, 0, 2);

Map<String, Object?> payload({
  int offsetSeconds = 0,
  double batteryWh = 400,
  double voltage = 78,
}) {
  final time = received.add(Duration(seconds: offsetSeconds));
  return {
    'device_id': deviceId,
    'ts': time.millisecondsSinceEpoch ~/ 1000 - 2,
    'received_at': time.millisecondsSinceEpoch,
    'battery': {'v': voltage, 'a': 100, 'p_out': 10000, 'wh': batteryWh},
    'mppt': {'v': 100, 'a': 50, 'p_in': 500, 'wh': 10},
  };
}

void main() {
  const validator = TelemetryValidator();

  test('membaca dua sumber dan membedakan detik dari milidetik', () {
    final sample = validator.parse(payload(), deviceId: deviceId)!;
    expect(sample.battery.powerW, 10000);
    expect(sample.mppt.powerW, 500);
    expect(sample.battery.energyWh, 400);
    expect(sample.mppt.energyWh, 10);
    expect(sample.receivedAt, received);
    expect(sample.measuredAt, received.subtract(const Duration(seconds: 2)));
    expect(sample.timestampEstimated, isFalse);
  });

  test('menolak sensor hilang, nilai tidak valid, dan ID berbeda', () {
    for (final bad in [
      payload()..remove('mppt'),
      payload(voltage: 100.1),
      payload(batteryWh: -1),
      payload(batteryWh: double.infinity),
      payload()..['received_at'] = null,
      payload()..['battery'] = {'v': '78', 'a': 5, 'p_out': 390, 'wh': 10},
      {'v': 80, 'i': 1, 'p': 80, 'e': 1, 'ts': 1764962000000},
    ]) {
      expect(validator.parse(bad, deviceId: deviceId), isNull);
    }
    expect(validator.parse(payload(), deviceId: 'flexe-02'), isNull);
  });

  test(
    'memakai waktu terima jika ts hilang, rusak, atau lebih dari 5 menit di depan',
    () {
      final atLimit = received.millisecondsSinceEpoch ~/ 1000 + 300;
      final matching = validator.parse(
        payload()..['ts'] = atLimit,
        deviceId: deviceId,
      )!;
      expect(matching.timestampEstimated, isFalse);
      for (final bad in [
        null,
        0,
        12.3,
        atLimit + 1,
        received.millisecondsSinceEpoch,
      ]) {
        final sample = validator.parse(
          payload()..['ts'] = bad,
          deviceId: deviceId,
        )!;
        expect(sample.timestampEstimated, isTrue);
        expect(sample.measuredAt, received);
      }
    },
  );

  test(
    'mengabaikan data duplikat dan terlambat tanpa menyegarkan perangkat',
    () {
      final initial = const TelemetryState().accept(
        payload(),
        deviceId: deviceId,
      );
      final duplicate = payload()
        ..['received_at'] = received.millisecondsSinceEpoch + 9000;
      expect(initial.accept(duplicate, deviceId: deviceId), same(initial));
      expect(
        initial.accept(payload(offsetSeconds: -5), deviceId: deviceId),
        same(initial),
      );
      const timeout = Duration(seconds: 30);
      expect(initial.isOffline(received.add(timeout), timeout), isFalse);
      expect(initial.isStale(received.add(timeout), timeout), isTrue);
      expect(
        initial.isOffline(
          received.add(timeout + const Duration(milliseconds: 1)),
          timeout,
        ),
        isTrue,
      );
    },
  );

  test('mempertahankan sampel valid dan menandai invalid keempat', () {
    var state = const TelemetryState().accept(payload(), deviceId: deviceId);
    final valid = state.sample;
    expect(state.accept(null, deviceId: deviceId), same(state));
    for (var i = 1; i <= 4; i++) {
      state = state.accept({}, deviceId: deviceId);
      expect(state.sample, same(valid));
      expect(state.hasInvalidData, i == 4);
    }
    expect(
      state.accept(payload(offsetSeconds: 5), deviceId: deviceId).invalidCount,
      0,
    );
  });

  test('mendeteksi reset pada batas 83 V dan mempertahankan status siklus', () {
    final initial = const TelemetryState().accept(
      payload(),
      deviceId: deviceId,
    );
    final beforeFull = initial.accept(
      payload(offsetSeconds: 5, batteryWh: 0, voltage: 82.9),
      deviceId: deviceId,
    );
    expect(beforeFull.cycle, EnergyCycle.resetNotAtFull);
    expect(
      beforeFull
          .accept(payload(offsetSeconds: 10, batteryWh: 25), deviceId: deviceId)
          .cycle,
      EnergyCycle.resetNotAtFull,
    );
    expect(
      initial
          .accept(
            payload(offsetSeconds: 5, batteryWh: 0, voltage: 83),
            deviceId: deviceId,
          )
          .cycle,
      EnergyCycle.resetAtFull,
    );
  });
}
