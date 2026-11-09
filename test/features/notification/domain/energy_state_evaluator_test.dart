import 'package:flex_e_monitor/features/management/domain/monitor_config.dart';
import 'package:flex_e_monitor/features/notification/domain/energy_state_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const evaluator = EnergyStateEvaluator();
  bool evaluate({
    bool previous = false,
    double soc = 50,
    double range = 25,
    bool stale = false,
  }) => evaluator.evaluate(
    wasCritical: previous,
    socPercent: soc,
    rangeKm: range,
    isStale: stale,
    config: const MonitorConfig(),
  );
  test('masuk kritis pada batas salah satu indikator', () {
    expect(evaluate(soc: 20), isTrue);
    expect(evaluate(range: 10), isTrue);
    expect(evaluate(soc: 20.1, range: 10.1), isFalse);
  });
  test('pulih hanya saat kedua batas pemulihan terpenuhi', () {
    expect(evaluate(previous: true, soc: 25, range: 12), isFalse);
    expect(evaluate(previous: true, soc: 24.9, range: 12), isTrue);
    expect(evaluate(previous: true, soc: 25, range: 11.9), isTrue);
    expect(evaluate(previous: true, soc: 22, range: 11), isTrue);
  });
  test('data usang mempertahankan status sebelumnya', () {
    expect(evaluate(soc: 0, range: 0, stale: true), isFalse);
    expect(evaluate(previous: true, stale: true), isTrue);
  });
  test('menggunakan ambang konfigurasi', () {
    expect(
      evaluator.evaluate(
        wasCritical: false,
        socPercent: 29,
        rangeKm: 30,
        isStale: false,
        config: const MonitorConfig(criticalSocPercent: 30),
      ),
      isTrue,
    );
  });
}
