import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/history_controller.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref
        .watch(visibleTripsProvider)
        .where((t) => t.id == tripId)
        .firstOrNull;
    if (trip == null) {
      return const Padding(
        padding: EdgeInsets.all(22),
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Perjalanan tidak tersedia',
          message: 'Riwayat ini berada di luar akses akun Anda.',
        ),
      );
    }
    final minutes = trip.endedAt.difference(trip.startedAt).inMinutes;
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'Ringkasan perjalanan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text('${trip.deviceId.toUpperCase()} • ${formatDate(trip.startedAt)}'),
        const SizedBox(height: 24),
        SurfaceCard(
          child: Column(
            children: [
              const Icon(
                Icons.task_alt_rounded,
                color: AppColors.mint,
                size: 44,
              ),
              const SizedBox(height: 14),
              Text(
                'Sesi selesai',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(trip.technicianName),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatTime(trip.startedAt)),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.blue,
                  ),
                  Text(formatTime(trip.endedAt)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                icon: Icons.route_rounded,
                label: 'Jarak tempuh',
                value: '${trip.distanceKm.toStringAsFixed(1)} km',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricTile(
                icon: Icons.timer_outlined,
                label: 'Durasi sesi',
                value: '$minutes menit',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                icon: Icons.bolt_rounded,
                label: 'Energi keluar',
                value: '${trip.energyOutWh.toStringAsFixed(1)} Wh',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricTile(
                icon: Icons.battery_5_bar_rounded,
                label: 'Baterai awal → akhir',
                value:
                    '${trip.socStartPercent.toStringAsFixed(0)} → ${trip.socEndPercent.toStringAsFixed(0)}%',
                color: AppColors.mint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const InfoBanner(
          message:
              'Ringkasan ini menggunakan data simulasi. Jejak GNSS dan sampel telemetri per perjalanan tersedia pada tahap integrasi perangkat.',
          icon: Icons.science_outlined,
        ),
      ],
    );
  }
}
