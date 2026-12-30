import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/fleet_controller.dart';
import 'vehicle_overview.dart';

class UnitDetailScreen extends ConsumerWidget {
  const UnitDetailScreen({super.key, required this.deviceId});
  final String deviceId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref
        .watch(visibleUnitsProvider)
        .where((u) => u.vehicle.deviceId == deviceId)
        .firstOrNull;
    if (unit == null) {
      return const Padding(
        padding: EdgeInsets.all(22),
        child: EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'Unit tidak tersedia',
          message: 'Kendaraan ini berada di luar sesi atau akses akun Anda.',
        ),
      );
    }
    final orphan =
        unit.vehicle.technicianUid != null &&
        ref.watch(demoClockProvider)().difference(unit.vehicle.locationAt) >
            const Duration(minutes: 60);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'Detail kendaraan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(unit.vehicle.technicianName ?? 'Kendaraan siap digunakan'),
        const SizedBox(height: 24),
        VehicleOverview(
          unit: unit,
          action: unit.vehicle.technicianUid == null
              ? null
              : OutlinedButton.icon(
                  onPressed: () => context.go('/map?unit=$deviceId'),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Lihat pada peta'),
                ),
        ),
        if (orphan) ...[
          const SizedBox(height: 16),
          const InfoBanner(
            message:
                'Lokasi sesi tidak diperbarui lebih dari 60 menit. Operator dapat melepas sesi yatim ini.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              final confirmed = await confirmAction(
                context,
                title: 'Lepas sesi yatim?',
                message:
                    'Kendaraan akan tersedia kembali dalam simulasi lokal.',
                action: 'Lepas sesi',
              );
              if (confirmed && context.mounted) {
                final saved = await ref
                    .read(fleetControllerProvider.notifier)
                    .releaseOrphan(deviceId);
                if (!saved && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Perubahan belum tersimpan. Coba lagi.'),
                    ),
                  );
                }
              }
            },
            child: const Text('Lepas sesi'),
          ),
        ],
      ],
    );
  }
}
