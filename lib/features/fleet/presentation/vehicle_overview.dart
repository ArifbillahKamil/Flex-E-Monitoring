import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/fleet_controller.dart';

class VehicleOverview extends ConsumerWidget {
  const VehicleOverview({super.key, required this.unit});
  final UnitView unit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = unit.vehicle;
    final color = unit.status == UnitStatus.critical
        ? AppColors.red
        : AppColors.mint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vehicle.name,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          vehicle.deviceId,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusPill(status: unit.status),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEEF0FF), Color(0xFFE2F8F1)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.electric_moped_rounded,
                        size: 92,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sisa baterai',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${unit.socPercent.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 37,
                            height: 1.1,
                            fontWeight: FontWeight.w900,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: unit.socPercent / 100,
                            minHeight: 7,
                            color: color,
                            backgroundColor: AppColors.line,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Berbasis energi Wh',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ESTIMASI JANGKAUAN',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${unit.rangeKm.toStringAsFixed(1)} km',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.route_outlined,
                    size: 34,
                    color: AppColors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const InfoBanner(
                message:
                    'Estimasi sederhana • acuan 36,5 Wh/km\nParameter model ML belum dimuat pada demo.',
                icon: Icons.auto_graph_rounded,
              ),
            ],
          ),
        ),
        if (unit.isStale) ...[
          const SizedBox(height: 14),
          InfoBanner(
            message:
                'Perangkat offline. Data energi usang, terakhir ${formatDate(vehicle.lastSeen)} ${formatTime(vehicle.lastSeen)}. Evaluasi peringatan ditunda.',
            icon: Icons.wifi_off_rounded,
            color: AppColors.muted,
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
        const SectionHeading(title: 'Perjalanan sesi ini'),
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
                label: 'Kecepatan simulasi',
                value: '${vehicle.speedKmh.toStringAsFixed(0)} km/jam',
                color: AppColors.mint,
              ),
            ),
          ],
        ),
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
                    '${(vehicle.voltageV * vehicle.currentA).toStringAsFixed(1)} W',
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
                    '${(vehicle.mpptVoltageV * vehicle.mpptCurrentA).toStringAsFixed(1)} W',
                secondLabel: 'Energi kumulatif',
                secondValue: '${vehicle.mpptWh.toStringAsFixed(1)} Wh',
              ),
            ],
          ),
        ),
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
    );
  }
}

class _EnergyRow extends ConsumerWidget {
  const _EnergyRow({
    required this.firstLabel,
    required this.firstValue,
    required this.secondLabel,
    required this.secondValue,
  });
  final String firstLabel;
  final String firstValue;
  final String secondLabel;
  final String secondValue;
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
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
