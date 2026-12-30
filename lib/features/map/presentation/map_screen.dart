import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/design_system.dart';
import '../../fleet/application/fleet_controller.dart';

// Dapat di-override saat widget test agar tidak mengunduh tile.
final mapTilesEnabledProvider = Provider<bool>((ref) => true);

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.deviceId});
  final String? deviceId;
  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  String? _selected;
  bool _tileFailed = false;
  @override
  void initState() {
    super.initState();
    _selected = widget.deviceId;
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final units = ref
        .watch(visibleUnitsProvider)
        .where((u) => u.vehicle.technicianUid != null)
        .toList();
    final unit =
        units.where((u) => u.vehicle.deviceId == _selected).firstOrNull ??
        units.firstOrNull;
    final tilesEnabled = ref.watch(mapTilesEnabledProvider);
    if (unit == null) {
      return ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(
            'Peta kendaraan',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          EmptyState(
            icon: Icons.location_off_outlined,
            title: 'Belum ada sesi aktif',
            message:
                'Mulai sesi bertugas dan pilih kendaraan untuk melihat posisi simulasi.',
            action: TextButton(
              onPressed: () => context.go('/home'),
              child: const Text('Ke beranda'),
            ),
          ),
        ],
      );
    }
    final position = LatLng(unit.vehicle.latitude, unit.vehicle.longitude);
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Text(
          'Peta kendaraan',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text('Posisi simulasi armada di Surabaya.'),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: 350,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: position,
                initialZoom: 13.5,
                minZoom: 5,
                maxZoom: 18,
                backgroundColor: const Color(0xFFE7EFED),
              ),
              children: [
                if (tilesEnabled)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.flexe.flex_e_monitor',
                    errorTileCallback: (tile, error, stackTrace) {
                      if (!_tileFailed && mounted) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) setState(() => _tileFailed = true);
                        });
                      }
                    },
                  ),
                MarkerLayer(
                  markers: [
                    for (final marker in units)
                      Marker(
                        point: LatLng(
                          marker.vehicle.latitude,
                          marker.vehicle.longitude,
                        ),
                        width: 62,
                        height: 62,
                        child: Semantics(
                          label: 'Posisi ${marker.vehicle.name}',
                          button: true,
                          child: GestureDetector(
                            onTap: () {
                              setState(
                                () => _selected = marker.vehicle.deviceId,
                              );
                              _mapController.move(
                                LatLng(
                                  marker.vehicle.latitude,
                                  marker.vehicle.longitude,
                                ),
                                _mapController.camera.zoom,
                              );
                            },
                            child: Opacity(
                              opacity: marker.locationIsStale ? .55 : 1,
                              child: Container(
                                margin: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: statusColor(marker.status),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: .15,
                                      ),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.electric_moped_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Align(
                  alignment: Alignment.bottomRight,
                  child: ColoredBox(
                    color: Colors.white,
                    child: Padding(
                      padding: EdgeInsets.all(5),
                      child: Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 10, color: AppColors.ink),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_tileFailed) ...[
          const SizedBox(height: 12),
          const InfoBanner(
            message:
                'Peta tidak dapat dimuat. Periksa koneksi internet. Marker posisi simulasi tetap tersedia.',
            icon: Icons.wifi_off_rounded,
            color: AppColors.muted,
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            for (final marker in units)
              ActionChip(
                label: Text(marker.vehicle.name),
                avatar: Icon(
                  Icons.circle,
                  color: statusColor(marker.status),
                  size: 9,
                ),
                onPressed: () {
                  setState(() => _selected = marker.vehicle.deviceId);
                  _mapController.move(
                    LatLng(marker.vehicle.latitude, marker.vehicle.longitude),
                    14,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      unit.vehicle.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  StatusPill(status: unit.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(unit.vehicle.technicianName ?? ''),
              const SizedBox(height: 12),
              Text(
                unit.hasEstimate
                    ? '${unit.socPercent.toStringAsFixed(0)}% baterai  •  ${unit.rangeKm.toStringAsFixed(1)} km jangkauan'
                    : 'Persentase dan jangkauan belum tersedia',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${unit.locationIsStale ? 'Lokasi terakhir diketahui' : 'Lokasi simulasi'} • ${formatTime(unit.vehicle.locationAt)}',
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _mapController.move(position, 15),
                    icon: const Icon(Icons.my_location_rounded, size: 18),
                    label: const Text('Pusatkan posisi'),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.push('/unit/${unit.vehicle.deviceId}'),
                    child: const Text('Detail unit'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const InfoBanner(
          message:
              'Koordinat adalah data contoh. Pada integrasi perangkat, lokasi berasal dari GNSS ponsel teknisi selama sesi bertugas.',
          icon: Icons.science_outlined,
        ),
      ],
    );
  }
}
