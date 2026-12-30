import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../../auth/application/auth_controller.dart';
import '../../fleet/application/fleet_controller.dart';
import '../../fleet/presentation/vehicle_overview.dart';
import '../../history/application/history_controller.dart';
import '../application/session_controller.dart';

class TechnicianScreen extends ConsumerStatefulWidget {
  const TechnicianScreen({super.key});
  @override
  ConsumerState<TechnicianScreen> createState() => _TechnicianScreenState();
}

class _TechnicianScreenState extends ConsumerState<TechnicianScreen> {
  String? _selectedDevice;
  bool _consent = false;
  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final session = ref.watch(sessionControllerProvider);
    final available = ref
        .watch(fleetControllerProvider)
        .where((v) => v.technicianUid == null)
        .toList();
    final unit = ref.watch(visibleUnitsProvider).firstOrNull;
    final trips = ref.watch(visibleTripsProvider);
    final selected = available.any((v) => v.deviceId == _selectedDevice)
        ? _selectedDevice
        : available.firstOrNull?.deviceId;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
      children: [
        Text(
          'Halo, ${user?.name.split(' ').first ?? 'Teknisi'}',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          session.isActive
              ? 'Tetap terhubung di setiap perjalanan.'
              : 'Siap untuk perjalanan hari ini?',
        ),
        const SizedBox(height: 24),
        if (session.failure == SessionFailure.storageUnavailable)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: InfoBanner(
              message:
                  'Sesi belum tersimpan. Periksa ruang penyimpanan lalu coba lagi.',
              color: AppColors.red,
            ),
          ),
        if (!session.isActive) ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.electric_moped_rounded,
                      size: 32,
                      color: AppColors.blue,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mulai sesi bertugas',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pilih kendaraan untuk mulai memantau energi dan mencatat perjalanan simulasi.',
                ),
                const SizedBox(height: 22),
                DropdownButtonFormField<String>(
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kendaraan tersedia',
                    prefixIcon: Icon(Icons.two_wheeler_rounded),
                  ),
                  items: [
                    for (final vehicle in available)
                      DropdownMenuItem(
                        value: vehicle.deviceId,
                        child: Text('${vehicle.name} • ${vehicle.deviceId}'),
                      ),
                  ],
                  onChanged: (value) => setState(() => _selectedDevice = value),
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _consent,
                  onChanged: (value) =>
                      setState(() => _consent = value ?? false),
                  title: const Text(
                    'Setujui simulasi pelacakan selama sesi bertugas',
                    style: TextStyle(fontSize: 13),
                  ),
                  subtitle: const Text(
                    'Lokasi demo digunakan untuk pratinjau alur izin.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
                if (session.failure == SessionFailure.locationDenied ||
                    session.failure == SessionFailure.vehicleUnavailable)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InfoBanner(
                      message: session.failure == SessionFailure.locationDenied
                          ? 'Persetujuan lokasi diperlukan untuk memulai sesi.'
                          : 'Kendaraan sudah digunakan. Pilih kendaraan lain.',
                      color: AppColors.red,
                    ),
                  ),
                GradientButton(
                  label: 'Mulai sesi',
                  icon: Icons.play_arrow_rounded,
                  onPressed: selected == null || session.isSaving
                      ? null
                      : () => ref
                            .read(sessionControllerProvider.notifier)
                            .start(selected, locationConsent: _consent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const InfoBanner(
            message:
                'Lokasi hanya digunakan selama sesi bertugas. Pada prototipe ini, posisi berasal dari data contoh di Surabaya.',
            icon: Icons.privacy_tip_outlined,
          ),
        ] else if (unit != null) ...[
          Row(
            children: [
              const Icon(Icons.circle, size: 8, color: AppColors.mint),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'SESI AKTIF • sejak ${formatTime(session.startedAt!)}',
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    color: AppColors.mint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: session.isSaving
                    ? null
                    : () async {
                        final confirmed = await confirmAction(
                          context,
                          title: 'Akhiri sesi bertugas?',
                          message:
                              'Perjalanan simulasi akan disimpan ke riwayat dan kendaraan dilepas.',
                          action: 'Akhiri sesi',
                        );
                        if (confirmed && mounted) {
                          await ref
                              .read(sessionControllerProvider.notifier)
                              .end();
                        }
                      },
                child: const Text(
                  'Akhiri',
                  style: TextStyle(color: AppColors.red),
                ),
              ),
            ],
          ),
          VehicleOverview(
            unit: unit,
            action: OutlinedButton.icon(
              onPressed: () => context.go('/map'),
              icon: const Icon(Icons.map_outlined),
              label: const Text('Lihat posisi kendaraan'),
            ),
          ),
        ],
        SectionHeading(
          title: 'Perjalanan terakhir',
          action: TextButton(
            onPressed: () => context.go('/history'),
            child: const Text('Lihat semua'),
          ),
        ),
        if (trips.isEmpty)
          const EmptyState(
            icon: Icons.route_outlined,
            title: 'Belum ada perjalanan',
            message: 'Riwayat akan muncul setelah sesi bertugas selesai.',
          ),
        for (final trip in trips.take(2))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.route_rounded, color: AppColors.blue),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.deviceId.toUpperCase(),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          formatDate(trip.startedAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${trip.distanceKm.toStringAsFixed(1)} km',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
