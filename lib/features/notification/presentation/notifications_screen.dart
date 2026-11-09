import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/notification_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(notificationControllerProvider);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text('Notifikasi', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        const Text('Peringatan energi selama sesi simulasi.'),
        const SizedBox(height: 24),
        if (alerts.isEmpty)
          const EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'Belum ada notifikasi',
            message:
                'Pilih skenario Kritis pada unit yang bertugas untuk mencoba peringatan energi.',
          ),
        for (final alert in alerts)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: AppColors.red),
                      SizedBox(width: 8),
                      Text(
                        'Energi kritis',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${alert.name} • ${alert.socPercent.toStringAsFixed(0)}% baterai\nEstimasi jangkauan ${alert.rangeKm.toStringAsFixed(1)} km',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatDate(alert.createdAt)} ${formatTime(alert.createdAt)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/unit/${alert.deviceId}'),
                    child: const Text('Lihat kendaraan'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
        const InfoBanner(
          message:
              'Peringatan dalam aplikasi muncul saat transisi ke kritis. Evaluasi ditunda saat data usang. Pengiriman notifikasi sistem dan FCM termasuk tahap integrasi.',
          icon: Icons.info_outline_rounded,
        ),
      ],
    );
  }
}
