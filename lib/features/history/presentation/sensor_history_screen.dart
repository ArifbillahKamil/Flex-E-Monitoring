import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../../telemetry/presentation/solar_sensor_screen.dart';
import '../application/sensor_history_provider.dart';

class SensorHistoryScreen extends ConsumerWidget {
  const SensorHistoryScreen({super.key, required this.benchTest});

  final bool benchTest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final samples = ref.watch(
      benchTest ? sensorBenchTestProvider : sensorHistoryProvider,
    );
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          benchTest ? 'Uji dua sensor tanpa beban' : 'Riwayat sensor Elektro',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        InfoBanner(
          message: benchTest
              ? 'Enam sampel yang direkam dari Firebase saat uji Elektro. Angka Wh adalah counter sejak reset sensor.'
              : 'Hingga 50 pembacaan terbaru yang disimpan selama layar sensor terbuka.',
          icon: Icons.sensors_rounded,
        ),
        const SizedBox(height: 12),
        for (final sample in samples)
          ExpansionTile(
            key: ValueKey(sample.timestamp),
            title: Text(
              '${formatDate(sample.timestamp.toLocal())} • ${formatTime(sample.timestamp.toLocal())}.${sample.timestamp.second.toString().padLeft(2, '0')}',
            ),
            childrenPadding: const EdgeInsets.only(bottom: 12),
            children: [
              SolarReadingCard(
                title: 'Panel surya',
                label: 'Kanal panel',
                icon: Icons.wb_sunny_outlined,
                color: AppColors.mint,
                reading: sample.panel,
                hasSample: true,
              ),
              const SizedBox(height: 8),
              SolarReadingCard(
                title: 'Baterai',
                label: 'Kanal baterai',
                icon: Icons.battery_charging_full_rounded,
                color: AppColors.blue,
                reading: sample.battery,
                hasSample: true,
              ),
            ],
          ),
      ],
    );
  }
}
