import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../../shared/widgets/design_system.dart';
import '../../auth/application/auth_controller.dart';
import '../application/fleet_controller.dart';
import 'unit_card.dart';

class FleetDashboardScreen extends ConsumerStatefulWidget {
  const FleetDashboardScreen({super.key});
  @override
  ConsumerState<FleetDashboardScreen> createState() =>
      _FleetDashboardScreenState();
}

class _FleetDashboardScreenState extends ConsumerState<FleetDashboardScreen> {
  UnitStatus? _filter;
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final units = ref.watch(visibleUnitsProvider);
    final filtered =
        units
            .where(
              (unit) =>
                  (_filter == null || unit.status == _filter) &&
                  '${unit.vehicle.name} ${unit.vehicle.technicianName ?? ''}'
                      .toLowerCase()
                      .contains(_search.toLowerCase()),
            )
            .toList()
          ..sort((a, b) => a.status.index.compareTo(b.status.index));
    final criticalCount = units
        .where((u) => u.status == UnitStatus.critical)
        .length;
    final user = ref.watch(authControllerProvider).user;
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
      children: [
        Text(
          'Halo, ${user?.name.split(' ').first ?? 'Operator'}',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Kondisi armada, dalam satu pandangan.'),
        const SizedBox(height: 24),
        SurfaceCard(
          color: AppColors.ink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.hub_outlined, color: Color(0xFFB5C1FF), size: 19),
                  SizedBox(width: 8),
                  Text(
                    'ARMADA ANDA',
                    style: TextStyle(
                      color: Color(0xFFB5C1FF),
                      letterSpacing: 1.6,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${units.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Text(
                        'unit terdaftar',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.electric_moped_rounded,
                    color: Color(0xFF9FE0D2),
                    size: 62,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  for (final status in UnitStatus.values)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, color: statusColor(status), size: 7),
                        const SizedBox(width: 5),
                        Text(
                          '${units.where((u) => u.status == status).length} ${status == UnitStatus.idle ? 'siap' : statusLabel(status).toLowerCase()}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        if (criticalCount > 0) ...[
          const SizedBox(height: 16),
          InfoBanner(
            message:
                '$criticalCount unit memiliki energi kritis. Tinjau kondisi unit sebelum melanjutkan operasional.',
            icon: Icons.warning_amber_rounded,
            color: AppColors.red,
          ),
        ],
        SectionHeading(
          title: 'Daftar kendaraan',
          action: TextButton(
            onPressed: () => context.go('/map'),
            child: const Text('Lihat peta'),
          ),
        ),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Cari kendaraan atau teknisi',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (value) => setState(() => _search = value),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
              ),
              for (final status in UnitStatus.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(statusLabel(status)),
                    selected: _filter == status,
                    onSelected: (_) => setState(() => _filter = status),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (filtered.isEmpty)
          const EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Unit tidak ditemukan',
            message: 'Coba kata pencarian atau filter status lainnya.',
          ),
        for (final unit in filtered) UnitCard(unit: unit),
        const SizedBox(height: 8),
        const Text(
          'Estimasi sederhana • konsumsi acuan 36,5 Wh/km\nSeluruh kendaraan dan posisi pada prototipe adalah simulasi.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}
