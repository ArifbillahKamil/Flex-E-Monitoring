import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../fleet/application/fleet_controller.dart';
import '../../notification/application/notification_controller.dart';
import '../../session/application/session_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.management = false});
  final bool management;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final config = ref.watch(monitorConfigProvider);
    final units = ref.watch(visibleUnitsProvider);
    final operator = user?.role == UserRole.operator;
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          management ? 'Pengelolaan' : 'Akun & pengaturan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 24),
        if (!management) ...[
          SurfaceCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: const Color(0xFFE8ECFF),
                  child: Text(
                    user?.name.substring(0, 1) ?? 'F',
                    style: const TextStyle(
                      fontSize: 30,
                      color: AppColors.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  user?.name ?? '',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(user?.email ?? ''),
                const SizedBox(height: 12),
                Text(
                  operator ? 'Operator armada' : 'Teknisi lapangan',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeading(title: 'Ruang kerja'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.blue,
                  ),
                  title: const Text('Notifikasi energi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/notifications'),
                ),
                if (operator)
                  ListTile(
                    leading: const Icon(
                      Icons.tune_rounded,
                      color: AppColors.blue,
                    ),
                    title: const Text('Pengguna, kendaraan & konfigurasi'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/management'),
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.shield_outlined,
                    color: AppColors.mint,
                  ),
                  title: const Text('Privasi lokasi'),
                  subtitle: const Text(
                    'Digunakan selama sesi bertugas. Retensi sampel produksi 90 hari.',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (management && operator) ...[
          const InfoBanner(
            message:
                'Pratinjau pengelolaan menggunakan data contoh. Pembuatan akun, pendaftaran kendaraan, dan penyimpanan konfigurasi akan dihubungkan ke Firebase pada tahap integrasi.',
          ),
          const SectionHeading(title: 'Pengguna internal'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: AppColors.blue,
                  ),
                  title: Text(user?.name ?? ''),
                  subtitle: const Text('Operator • akun demo'),
                ),
                for (final unit in units.where(
                  (u) => u.vehicle.technicianUid != null,
                ))
                  ListTile(
                    leading: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.mint,
                    ),
                    title: Text(unit.vehicle.technicianName ?? ''),
                    subtitle: Text('Teknisi • ${unit.vehicle.name}'),
                  ),
                const ListTile(
                  leading: Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.mint,
                  ),
                  title: Text('Andreas Nababan'),
                  subtitle: Text('Teknisi • akun demo'),
                ),
              ],
            ),
          ),
          const SectionHeading(title: 'Kendaraan terdaftar'),
          SurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final unit in units)
                  ListTile(
                    leading: const Icon(
                      Icons.electric_moped_rounded,
                      color: AppColors.blue,
                    ),
                    title: Text(unit.vehicle.name),
                    subtitle: Text(unit.vehicle.deviceId),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/unit/${unit.vehicle.deviceId}'),
                  ),
              ],
            ),
          ),
          const SectionHeading(title: 'Konfigurasi acuan'),
          SurfaceCard(
            child: Column(
              children: [
                _ConfigRow(
                  label: 'Perangkat offline',
                  value: '> ${config.offlineSeconds} detik',
                ),
                _ConfigRow(
                  label: 'Masuk kritis',
                  value:
                      '≤ ${config.criticalSocPercent.toStringAsFixed(0)}% atau ≤ ${config.criticalRangeKm.toStringAsFixed(0)} km',
                ),
                _ConfigRow(
                  label: 'Pulih normal',
                  value:
                      '≥ ${config.recoverSocPercent.toStringAsFixed(0)}% dan ≥ ${config.recoverRangeKm.toStringAsFixed(0)} km',
                ),
                _ConfigRow(
                  label: 'Kapasitas pakai',
                  value: '${config.usableCapacityWh.toStringAsFixed(0)} Wh',
                ),
                _ConfigRow(
                  label: 'Faktor MPPT',
                  value: '${config.mpptConversionFactor}',
                ),
                _ConfigRow(
                  label: 'Baseline demo',
                  value: '${config.fallbackWhPerKm} Wh/km',
                ),
                const _ConfigRow(
                  label: 'Status model ML',
                  value: 'Belum dimuat',
                ),
              ],
            ),
          ),
        ],
        if (!management) ...[
          const SizedBox(height: 24),
          const InfoBanner(
            message:
                'Login, sesi bertugas, dan riwayat tersimpan di perangkat ini. Untuk mengganti peran, keluar lalu pilih akun demo lainnya.',
            icon: Icons.science_outlined,
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: ref.watch(sessionControllerProvider).isSaving
                ? null
                : () async {
                    final active = ref.read(sessionControllerProvider).isActive;
                    final confirmed = await confirmAction(
                      context,
                      title: 'Keluar dari akun?',
                      message: active
                          ? 'Sesi bertugas aktif akan diakhiri dan disimpan ke riwayat simulasi.'
                          : 'Anda dapat masuk kembali dengan akun demo.',
                      action: 'Keluar',
                    );
                    if (!confirmed || !context.mounted) return;
                    final ended = await ref
                        .read(sessionControllerProvider.notifier)
                        .end();
                    if (!context.mounted) return;
                    if (!ended) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Sesi belum tersimpan. Coba keluar lagi.',
                          ),
                        ),
                      );
                      return;
                    }
                    final loggedOut = await ref
                        .read(authControllerProvider.notifier)
                        .logout();
                    if (!context.mounted) return;
                    if (!loggedOut) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Status logout belum tersimpan. Coba lagi.',
                          ),
                        ),
                      );
                      return;
                    }
                    ref.read(notificationControllerProvider.notifier).clear();
                  },
            icon: const Icon(Icons.logout_rounded, color: AppColors.red),
            label: const Text('Keluar', style: TextStyle(color: AppColors.red)),
          ),
        ],
      ],
    );
  }
}

class _ConfigRow extends ConsumerWidget {
  const _ConfigRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
  );
}
