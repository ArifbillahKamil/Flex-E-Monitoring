import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../../shared/widgets/design_system.dart';
import '../../telemetry/application/telemetry_provider.dart';
import '../application/fleet_controller.dart';
import 'unit_card.dart';

class FleetDashboardScreen extends ConsumerStatefulWidget {
  const FleetDashboardScreen({super.key});

  @override
  ConsumerState<FleetDashboardScreen> createState() =>
      _FleetDashboardScreenState();
}

class _FleetDashboardScreenState extends ConsumerState<FleetDashboardScreen> {
  final _search = TextEditingController();
  UnitStatus? _filter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() => setState(() {
    _search.clear();
    _filter = null;
  });

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(visibleUnitsProvider);
    final fromEmulator = ref.watch(telemetryRepositoryProvider) != null;
    final query = _search.text.trim().toLowerCase();
    final filtered =
        units.where((unit) {
          final vehicle = unit.vehicle;
          final searchable =
              '${vehicle.deviceId} ${vehicle.name} ${vehicle.technicianName ?? ''}';
          return (_filter == null || unit.status == _filter) &&
              searchable.toLowerCase().contains(query);
        }).toList()..sort((a, b) {
          final priority = a.status.index.compareTo(b.status.index);
          return priority != 0
              ? priority
              : a.vehicle.name.compareTo(b.vehicle.name);
        });
    final counts = {
      for (final status in UnitStatus.values)
        status: units.where((unit) => unit.status == status).length,
    };

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      children: [
        Text(
          'Armada kendaraan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.electric_moped_rounded,
                    color: AppColors.blue,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${units.length} unit terdaftar',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final pair in [
                [UnitStatus.critical, UnitStatus.offline],
                [UnitStatus.active, UnitStatus.idle],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final status in pair)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: status == pair.first ? 8 : 0,
                            ),
                            child: _StatusFilter(
                              status: status,
                              count: counts[status]!,
                              selected: _filter == status,
                              onSelected: () => setState(
                                () =>
                                    _filter = _filter == status ? null : status,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              Text(
                fromEmulator
                    ? 'Data energi dari Firebase Emulator'
                    : 'Data energi simulasi',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.push('/sensor-test'),
          icon: const Icon(Icons.sensors_rounded),
          label: const Text('Uji sensor Elektro'),
        ),
        SectionHeading(
          title: 'Daftar kendaraan',
          action: TextButton.icon(
            onPressed: () => context.go('/map'),
            icon: const Icon(Icons.map_outlined, size: 18),
            label: const Text('Lihat peta'),
          ),
        ),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Cari kendaraan atau teknisi',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                '${filtered.length} dari ${units.length} kendaraan',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (_filter != null || query.isNotEmpty)
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Reset filter'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (filtered.isEmpty)
          EmptyState(
            icon: Icons.search_off_rounded,
            title: units.isEmpty
                ? 'Belum ada kendaraan'
                : 'Unit tidak ditemukan',
            message: units.isEmpty
                ? 'Kendaraan terdaftar akan tampil di sini.'
                : 'Coba kata kunci lain atau reset filter.',
          ),
        for (final unit in filtered) UnitCard(unit: unit),
      ],
    );
  }
}

class _StatusFilter extends ConsumerWidget {
  const _StatusFilter({
    required this.status,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  final UnitStatus status;
  final int count;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tint = statusColor(status);
    return Semantics(
      button: true,
      selected: selected,
      label: '${statusLabel(status)}, $count kendaraan',
      child: Material(
        color: tint.withValues(alpha: selected ? .17 : .075),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppColors.ink : Colors.transparent,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onSelected,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        switch (status) {
                          UnitStatus.critical => Icons.warning_amber_rounded,
                          UnitStatus.offline => Icons.wifi_off_rounded,
                          UnitStatus.active => Icons.route_rounded,
                          UnitStatus.idle => Icons.check_circle_outline_rounded,
                        },
                        size: 17,
                        color: AppColors.ink,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$count',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (selected)
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.ink,
                        ),
                    ],
                  ),
                  Text(
                    statusLabel(status),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
