import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/fleet_controller.dart';

class VehicleOverview extends ConsumerWidget {
  const VehicleOverview({super.key, required this.unit, this.action});
  final UnitView unit;
  final Widget? action;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = unit.vehicle;
    final color = unit.isStale || !unit.hasEstimate
        ? AppColors.muted
        : unit.status == UnitStatus.critical
        ? AppColors.red
        : AppColors.mint;
    final readingTime =
        '${formatDate(vehicle.lastSeen)} • ${formatTime(vehicle.lastSeen)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    vehicle.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  StatusPill(status: unit.status),
                ],
              ),
              Text(
                vehicle.deviceId,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const Divider(),
              if (unit.hasEstimate) ...[
                _EnergyRow(
                  firstLabel: 'Sisa baterai',
                  firstValue: '${unit.socPercent.toStringAsFixed(0)}%',
                  secondLabel: 'Estimasi jangkauan',
                  secondValue: '${unit.rangeKm.toStringAsFixed(1)} km',
                  summary: true,
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  semanticsLabel: 'Sisa baterai',
                  value: unit.socPercent / 100,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  color: color,
                  backgroundColor: AppColors.line,
                ),
                const SizedBox(height: 8),
                const Text('Estimasi sederhana'),
              ] else
                Text(
                  'Baterai dan jangkauan belum tersedia',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              const SizedBox(height: 12),
              Text(
                unit.usesEmulator
                    ? 'Data energi dari Firebase Emulator'
                    : 'Data energi simulasi',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (unit.hasEnergy)
                Text(
                  unit.isStale
                      ? 'Data usang • diterima $readingTime'
                      : 'Data diterima $readingTime',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
            ],
          ),
        ),
        if (unit.telemetryError) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message:
                'Gagal membaca telemetri. Periksa koneksi Firebase Emulator.',
          ),
        ],
        if (unit.invalidTelemetry) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message:
                'Data perangkat tidak valid. Pembacaan terakhir yang valid dipertahankan.',
          ),
        ],
        if (!unit.hasEnergy &&
            !unit.telemetryError &&
            !unit.invalidTelemetry) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message: 'Menunggu telemetri yang valid untuk kendaraan ini.',
          ),
        ],
        if (unit.timestampEstimated) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message: 'Waktu pengukuran diperkirakan dari waktu penerimaan.',
          ),
        ],
        if (unit.hasEnergy && !unit.hasEstimate) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message:
                'Counter energi direset sebelum baterai penuh. Persentase dan jangkauan menunggu kalibrasi.',
          ),
        ],
        if (unit.status == UnitStatus.critical && !unit.isStale) ...[
          const SizedBox(height: 14),
          const InfoBanner(
            message:
                'Energi kritis. Tinjau kondisi baterai dan pertimbangkan pengisian daya sebelum melanjutkan perjalanan.',
            icon: Icons.warning_amber_rounded,
            color: AppColors.red,
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: action),
        ],
        if (vehicle.technicianUid != null) ...[
          const SectionHeading(title: 'Perjalanan simulasi'),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  icon: Icons.route_rounded,
                  label: 'Jarak tempuh',
                  value: '${vehicle.distanceKm.toStringAsFixed(1)} km',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricTile(
                  icon: Icons.speed_rounded,
                  label: 'Kecepatan',
                  value: '${vehicle.speedKmh.toStringAsFixed(0)} km/jam',
                  color: AppColors.mint,
                ),
              ),
            ],
          ),
        ],
        if (unit.hasEnergy) ...[
          const SectionHeading(title: 'Telemetri energi'),
          SurfaceCard(
            child: Column(
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.battery_charging_full_rounded,
                      color: AppColors.blue,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Baterai • Pout',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EnergyRow(
                  firstLabel: 'Tegangan',
                  firstValue: '${vehicle.voltageV.toStringAsFixed(1)} V',
                  secondLabel: 'Arus',
                  secondValue: '${vehicle.currentA.toStringAsFixed(1)} A',
                ),
                const SizedBox(height: 16),
                _EnergyRow(
                  firstLabel: 'Daya keluar',
                  firstValue:
                      '${(vehicle.batteryPowerW ?? vehicle.voltageV * vehicle.currentA).toStringAsFixed(1)} W',
                  secondLabel: 'Energi kumulatif',
                  secondValue: '${vehicle.batteryWh.toStringAsFixed(1)} Wh',
                ),
                const Divider(),
                const Row(
                  children: [
                    Icon(
                      Icons.wb_sunny_outlined,
                      color: AppColors.mint,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Panel surya • MPPT / Pin',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _EnergyRow(
                  firstLabel: 'Tegangan',
                  firstValue: '${vehicle.mpptVoltageV.toStringAsFixed(1)} V',
                  secondLabel: 'Arus',
                  secondValue: '${vehicle.mpptCurrentA.toStringAsFixed(1)} A',
                ),
                const SizedBox(height: 16),
                _EnergyRow(
                  firstLabel: 'Daya masuk',
                  firstValue:
                      '${(vehicle.mpptPowerW ?? vehicle.mpptVoltageV * vehicle.mpptCurrentA).toStringAsFixed(1)} W',
                  secondLabel: 'Energi kumulatif',
                  secondValue: '${vehicle.mpptWh.toStringAsFixed(1)} Wh',
                ),
              ],
            ),
          ),
        ],
        if (!unit.usesEmulator) ...[
          const SectionHeading(title: 'Kontrol simulasi'),
          const Text(
            'Ubah skenario untuk meninjau status UI. Tambah jarak hanya tersedia saat perangkat online.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final scenario in DemoScenario.values)
                OutlinedButton(
                  onPressed: vehicle.technicianUid == null
                      ? null
                      : () => ref
                            .read(fleetControllerProvider.notifier)
                            .simulate(vehicle.deviceId, scenario),
                  child: Text(switch (scenario) {
                    DemoScenario.normal => 'Normal',
                    DemoScenario.critical => 'Kritis',
                    DemoScenario.offline => 'Offline',
                  }),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: unit.isStale || vehicle.technicianUid == null
                  ? null
                  : () => ref
                        .read(fleetControllerProvider.notifier)
                        .advance(vehicle.deviceId),
              icon: const Icon(Icons.add_road_rounded),
              label: const Text('Simulasikan perjalanan +1 km'),
            ),
          ),
        ],
      ],
    );
  }
}

class _EnergyRow extends ConsumerWidget {
  const _EnergyRow({
    required this.firstLabel,
    required this.firstValue,
    required this.secondLabel,
    required this.secondValue,
    this.summary = false,
  });
  final String firstLabel;
  final String firstValue;
  final String secondLabel;
  final String secondValue;
  final bool summary;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    children: [
      for (final pair in [(firstLabel, firstValue), (secondLabel, secondValue)])
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pair.$1,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 3),
              Text(
                pair.$2,
                style: summary
                    ? Theme.of(context).textTheme.headlineMedium
                    : Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
    ],
  );
}
