import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../application/solar_live_provider.dart';
import '../domain/telemetry_sample.dart';

class SolarSensorScreen extends ConsumerWidget {
  const SolarSensorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(solarLiveProvider);
    final view = reading.asData?.value;
    final sample = view?.sample;
    final timestamp = sample?.timestamp.toLocal();
    final message = switch (view?.status) {
      SolarReadingStatus.example =>
        'Snapshot contoh dari uji Elektro sebelum pemasangan sensor dikoreksi.',
      SolarReadingStatus.waiting => 'Menunggu pembacaan dari ESP32.',
      SolarReadingStatus.fresh => 'Pembacaan terkini dari Firebase Elektro.',
      SolarReadingStatus.stale =>
        'Data usang. Angka di bawah berasal dari pembacaan terakhir.',
      SolarReadingStatus.invalid =>
        'Data atau waktu pembacaan dari Firebase tidak valid.',
      SolarReadingStatus.unreachable =>
        'Firebase Elektro tidak dapat dihubungi.',
      SolarReadingStatus.denied => 'Firebase menolak akses baca data uji.',
      SolarReadingStatus.storageUnavailable =>
        'Pembacaan diterima, tetapi belum tersimpan di riwayat perangkat.',
      null =>
        reading.hasError
            ? 'Pembacaan tidak dapat dimuat.'
            : 'Memuat pembacaan sensor…',
    };
    final hasReadIssue = switch (view?.status) {
      SolarReadingStatus.invalid ||
      SolarReadingStatus.unreachable ||
      SolarReadingStatus.denied ||
      SolarReadingStatus.storageUnavailable => true,
      _ => false,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      children: [
        Text(
          'Uji sensor Elektro',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          ref.watch(solarLiveRepositoryProvider) == null
              ? 'Sumber: data contoh'
              : 'Sumber: Firebase Elektro',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        InfoBanner(
          message:
              hasReadIssue &&
                  view?.status != SolarReadingStatus.storageUnavailable &&
                  sample != null
              ? '$message Angka di bawah berasal dari pembacaan valid terakhir.'
              : message,
          icon: Icons.sensors_rounded,
          color: hasReadIssue || reading.hasError
              ? AppColors.red
              : AppColors.blue,
        ),
        if (timestamp != null) ...[
          const SizedBox(height: 12),
          Text(
            'Waktu data: ${formatDate(timestamp)} • ${formatTime(timestamp)}.${timestamp.second.toString().padLeft(2, '0')}',
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 16),
        SolarReadingCard(
          title: 'Panel surya',
          label: 'Kanal panel',
          icon: Icons.wb_sunny_outlined,
          color: AppColors.mint,
          reading: sample?.panel,
          hasSample: sample != null,
        ),
        const SizedBox(height: 12),
        SolarReadingCard(
          title: 'Baterai',
          label: 'Kanal baterai',
          icon: Icons.battery_charging_full_rounded,
          color: AppColors.blue,
          reading: sample?.battery,
          hasSample: sample != null,
        ),
      ],
    );
  }
}

class SolarReadingCard extends ConsumerWidget {
  const SolarReadingCard({
    super.key,
    required this.title,
    required this.label,
    required this.icon,
    required this.color,
    required this.reading,
    required this.hasSample,
  });

  final String title;
  final String label;
  final IconData icon;
  final Color color;
  final EnergyReading? reading;
  final bool hasSample;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = reading;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 26),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    Text(label, style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (sample == null)
            Text(hasSample ? 'Sensor tidak tersedia' : 'Belum ada pembacaan')
          else
            for (final row in [
              [
                ('Tegangan', _measurement(sample.voltageV, 'V')),
                ('Arus', _measurement(sample.currentA, 'A')),
              ],
              [
                ('Daya', _measurement(sample.powerW, 'W')),
                ('Energi sejak reset', _measurement(sample.energyWh, 'Wh')),
              ],
            ])
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (label, value) in row)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              value,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _measurement(double value, String unit) =>
      '${value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',')} $unit';
}
