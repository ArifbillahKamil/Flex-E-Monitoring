import 'dart:convert';

import 'package:flex_e_monitor/features/telemetry/domain/solar_live_sample.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> firmwarePayload() =>
    jsonDecode('''
{
  "panel": {"ok": true, "tegangan": 18.52, "arus": 2.35, "daya": 43.5, "energi": 120},
  "baterai": {"ok": true, "tegangan": 76.40, "arus": 1.80, "daya": 137.5, "energi": 85},
  "timestamp": 1796718360000
}
''')
        as Map<String, Object?>;

void main() {
  test('membaca kanal panel dan baterai secara terpisah', () {
    final sample = SolarLiveSample.parse(firmwarePayload())!;
    expect(sample.timestamp.millisecondsSinceEpoch, 1796718360000);
    final panel = sample.panel!;
    final battery = sample.battery!;
    expect(
      [panel.voltageV, panel.currentA, panel.powerW, panel.energyWh],
      [18.52, 2.35, 43.5, 120],
    );
    expect(
      [battery.voltageV, battery.currentA, battery.powerW, battery.energyWh],
      [76.4, 1.8, 137.5, 85],
    );
  });

  test('memakai kanal baru dan timestamp ketika field lama masih ada', () {
    final sample = SolarLiveSample.parse(
      jsonDecode('''
{
  "alarm": "OK",
  "baterai": {
    "alarm_rendah": 0, "alarm_tinggi": 0, "arus": 2.81,
    "daya": 37.9, "energi": 14, "ok": true, "tegangan": 13.49
  },
  "panel": {
    "alarm_rendah": 0, "alarm_tinggi": 0, "arus": 1.94,
    "daya": 162.9, "energi": 41, "ok": true, "tegangan": 84.02
  },
  "timestamp": 1798196988402,
  "ts": 1792737717346,
  "pzem": true,
  "rssi": -62,
  "v": 22.19,
  "i": 0,
  "p": 0,
  "e": 2
}
'''),
    )!;
    expect(sample.timestamp.millisecondsSinceEpoch, 1798196988402);
    final panel = sample.panel!;
    final battery = sample.battery!;
    expect(
      [panel.voltageV, panel.currentA, panel.powerW, panel.energyWh],
      [84.02, 1.94, 162.9, 41],
    );
    expect(
      [battery.voltageV, battery.currentA, battery.powerW, battery.energyWh],
      [13.49, 2.81, 37.9, 14],
    );
  });

  test(
    'mengabaikan nilai sensor yang gagal dan mempertahankan sensor lain',
    () {
      final raw = firmwarePayload();
      (raw['panel']! as Map<String, Object?>)['ok'] = false;
      final sample = SolarLiveSample.parse(raw)!;
      expect(sample.panel, isNull);
      expect(sample.battery!.energyWh, 85);

      final unavailable = SolarLiveSample.parse(
        raw..['baterai'] = {'ok': false},
      )!;
      expect(unavailable.panel, isNull);
      expect(unavailable.battery, isNull);
    },
  );

  test('menolak payload satu sensor, detik, dan pembacaan rusak', () {
    expect(SolarLiveSample.parse({'ts': 1796718360000, 'v': 18.52}), isNull);
    for (final invalid in [
      null,
      '1796718360000',
      1796718360,
      1796718360000.5,
      double.infinity,
    ]) {
      expect(
        SolarLiveSample.parse(firmwarePayload()..['timestamp'] = invalid),
        isNull,
      );
    }
    for (final invalid in [null, '120', -1, double.nan]) {
      final raw = firmwarePayload();
      (raw['panel']! as Map<String, Object?>)['energi'] = invalid;
      expect(SolarLiveSample.parse(raw), isNull);
    }
  });
}
