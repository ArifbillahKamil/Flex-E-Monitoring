import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/fleet_controller.dart';

class UnitCard extends ConsumerWidget {
  const UnitCard({super.key, required this.unit});
  final UnitView unit;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).textTheme;
    final readingTime =
        '${formatDate(unit.vehicle.lastSeen)} • ${formatTime(unit.vehicle.lastSeen)}';
    final readingStatus = switch (unit) {
      UnitView(telemetryError: true) => 'Gagal membaca data energi',
      UnitView(invalidTelemetry: true) => 'Data energi tidak valid',
      UnitView(hasEnergy: false) => 'Menunggu data energi',
      UnitView(isStale: true) => 'Data usang • diterima $readingTime',
      _ => 'Data diterima $readingTime',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => context.push('/unit/${unit.vehicle.deviceId}'),
          child: SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.blue.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.electric_moped_rounded,
                        color: AppColors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            unit.vehicle.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            unit.vehicle.technicianName ?? 'Belum ada teknisi',
                            style: scheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                StatusPill(status: unit.status),
                const Divider(),
                if (unit.hasEstimate)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _CardMetric(
                          label: 'Sisa baterai',
                          value: '${unit.socPercent.toStringAsFixed(0)}%',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CardMetric(
                          label: 'Estimasi jangkauan',
                          value: '${unit.rangeKm.toStringAsFixed(1)} km',
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'Baterai dan jangkauan belum tersedia',
                    style: scheme.bodyMedium,
                  ),
                const SizedBox(height: 12),
                Text(readingStatus, style: scheme.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CardMetric extends ConsumerWidget {
  const _CardMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      Text(label, style: Theme.of(context).textTheme.bodyMedium),
    ],
  );
}
