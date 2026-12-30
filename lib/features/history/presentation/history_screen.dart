import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../application/history_controller.dart';
import '../application/sensor_history_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(visibleTripsProvider);
    final operator =
        ref.watch(authControllerProvider).user?.role == UserRole.operator;
    final sensorSamples = ref.watch(sensorHistoryProvider);
    final benchTest = ref.watch(sensorBenchTestProvider);
    final distance = trips.fold(0.0, (sum, trip) => sum + trip.distanceKm);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'Riwayat perjalanan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Catatan perjalanan dan pembacaan sensor yang tersimpan.'),
        if (operator && (sensorSamples.isNotEmpty || benchTest.isNotEmpty)) ...[
          const SectionHeading(title: 'Riwayat sensor Elektro'),
          SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                if (benchTest.isNotEmpty)
                  ListTile(
                    title: const Text('Uji dua sensor tanpa beban'),
                    subtitle: Text(
                      '${formatDate(benchTest.first.timestamp.toLocal())} • ${benchTest.length} sampel',
                    ),
                    leading: const Icon(Icons.science_outlined),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/sensor-history/bench'),
                  ),
                if (sensorSamples.isNotEmpty)
                  ListTile(
                    title: const Text('Pembacaan Firebase tersimpan'),
                    subtitle: Text(
                      '${sensorSamples.length} sampel di perangkat ini',
                    ),
                    leading: const Icon(Icons.sensors_rounded),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/sensor-history/live'),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: MetricTile(
                icon: Icons.route_rounded,
                label: 'Total jarak simulasi',
                value: '${distance.toStringAsFixed(1)} km',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MetricTile(
                icon: Icons.fact_check_outlined,
                label: 'Sesi selesai',
                value: '${trips.length} sesi',
                color: AppColors.mint,
              ),
            ),
          ],
        ),
        const SectionHeading(title: 'Semua perjalanan'),
        if (trips.isEmpty)
          const EmptyState(
            icon: Icons.history_rounded,
            title: 'Belum ada riwayat',
            message: 'Akhiri sesi bertugas untuk menyimpan perjalanan.',
          ),
        for (final trip in trips)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () => context.push('/trip/${trip.id}'),
                child: SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF1FF),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.route_outlined,
                              color: AppColors.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  trip.deviceId.toUpperCase(),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                Text(
                                  trip.technicianName,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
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
                      const SizedBox(height: 16),
                      Text(
                        '${formatDate(trip.startedAt)} • ${formatTime(trip.startedAt)}–${formatTime(trip.endedAt)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 18,
                        children: [
                          Text(
                            '${trip.distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${trip.energyOutWh.toStringAsFixed(1)} Wh',
                            style: const TextStyle(color: AppColors.blue),
                          ),
                          const Text(
                            'Selesai',
                            style: TextStyle(color: AppColors.mint),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        const InfoBanner(
          message:
              'Perjalanan simulasi yang selesai tersimpan di perangkat ini.',
          icon: Icons.science_outlined,
        ),
      ],
    );
  }
}
