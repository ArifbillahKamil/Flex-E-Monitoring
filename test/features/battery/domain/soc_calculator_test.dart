import 'package:flex_e_monitor/features/battery/domain/soc_calculator.dart';
import 'package:flex_e_monitor/features/management/domain/monitor_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = SocCalculator();
  const config = MonitorConfig();
  test('mengurangi energi baterai dengan kontribusi MPPT', () {
    expect(
      calculator.fromEnergy(batteryWh: 421.5, mpptWh: 36.2, config: config),
      closeTo(77.3883, .001),
    );
  });
  test('membatasi persentase pada nol dan seratus', () {
    expect(
      calculator.fromEnergy(batteryWh: 2000, mpptWh: 0, config: config),
      0,
    );
    expect(
      calculator.fromEnergy(batteryWh: 0, mpptWh: 50, config: config),
      100,
    );
    expect(
      calculator.fromEnergy(batteryWh: 1728, mpptWh: 0, config: config),
      0,
    );
  });
  test('menggunakan konfigurasi kapasitas dan faktor konversi', () {
    expect(
      calculator.fromEnergy(
        batteryWh: 500,
        mpptWh: 100,
        config: const MonitorConfig(
          usableCapacityWh: 1000,
          mpptConversionFactor: .5,
        ),
      ),
      closeTo(55, .000001),
    );
  });
}
