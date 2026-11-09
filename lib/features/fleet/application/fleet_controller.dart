import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../battery/domain/soc_calculator.dart';
import '../../management/domain/monitor_config.dart';
import '../../notification/domain/energy_state_evaluator.dart';
import '../data/demo_fleet_repository.dart';
import '../domain/fleet_repository.dart';

final fleetRepositoryProvider = Provider<FleetRepository>(
  (ref) => DemoFleetRepository(),
);
final demoClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final monitorConfigProvider = Provider<MonitorConfig>(
  (ref) => const MonitorConfig(),
);
final clockTickProvider = StreamProvider<int>(
  (ref) => Stream.periodic(const Duration(seconds: 5), (tick) => tick),
);

class UnitView {
  const UnitView({
    required this.vehicle,
    required this.socPercent,
    required this.rangeKm,
    required this.status,
    required this.isStale,
    required this.locationIsStale,
  });
  final VehicleSnapshot vehicle;
  final double socPercent;
  final double rangeKm;
  final UnitStatus status;
  final bool isStale;
  final bool locationIsStale;
}

final unitViewsProvider = Provider<List<UnitView>>((ref) {
  ref.watch(clockTickProvider);
  final config = ref.watch(monitorConfigProvider);
  final now = ref.watch(demoClockProvider)();
  return List.unmodifiable(
    ref.watch(fleetControllerProvider).map((vehicle) {
      final soc = const SocCalculator().fromEnergy(
        batteryWh: vehicle.batteryWh,
        mpptWh: vehicle.mpptWh,
        config: config,
      );
      final range =
          soc / 100 * config.usableCapacityWh / config.fallbackWhPerKm;
      final stale =
          now.difference(vehicle.lastSeen).inSeconds > config.offlineSeconds;
      final critical = const EnergyStateEvaluator().evaluate(
        wasCritical: vehicle.isCritical,
        socPercent: soc,
        rangeKm: range,
        isStale: stale,
        config: config,
      );
      return UnitView(
        vehicle: vehicle,
        socPercent: soc,
        rangeKm: range,
        status: critical
            ? UnitStatus.critical
            : stale
            ? UnitStatus.offline
            : vehicle.technicianUid != null
            ? UnitStatus.active
            : UnitStatus.idle,
        isStale: stale,
        locationIsStale:
            now.difference(vehicle.locationAt).inSeconds >
            config.offlineSeconds,
      );
    }),
  );
});

final visibleUnitsProvider = Provider<List<UnitView>>((ref) {
  final user = ref.watch(authControllerProvider).user;
  final all = ref.watch(unitViewsProvider);
  if (user == null) return const [];
  if (user.role == UserRole.operator) return all;
  return List.unmodifiable(
    all.where((u) => u.vehicle.technicianUid == user.uid),
  );
});

enum DemoScenario { normal, critical, offline }

class FleetController extends Notifier<List<VehicleSnapshot>> {
  @override
  List<VehicleSnapshot> build() => List.unmodifiable(
    ref
        .watch(fleetRepositoryProvider)
        .initialVehicles(ref.watch(demoClockProvider)()),
  );

  bool claim(String deviceId, String uid, String name) {
    if (state.any((v) => v.technicianUid == uid)) return false;
    final index = state.indexWhere(
      (v) => v.deviceId == deviceId && v.technicianUid == null,
    );
    if (index < 0) return false;
    final now = ref.read(demoClockProvider)();
    _replace(
      state[index].copyWith(
        technicianUid: uid,
        technicianName: name,
        distanceKm: 0,
        lastSeen: now,
        locationAt: now,
      ),
    );
    return true;
  }

  void release(String deviceId) {
    final vehicle = state.where((v) => v.deviceId == deviceId).firstOrNull;
    if (vehicle != null) {
      _replace(vehicle.copyWith(release: true, speedKmh: 0, currentA: 0));
    }
  }

  void simulate(String deviceId, DemoScenario scenario) {
    final vehicle = state.where((v) => v.deviceId == deviceId).firstOrNull;
    if (vehicle == null || vehicle.technicianUid == null) return;
    final now = ref.read(demoClockProvider)();
    final offline = scenario == DemoScenario.offline;
    _replace(
      vehicle.copyWith(
        batteryWh: scenario == DemoScenario.critical
            ? 1460
            : scenario == DemoScenario.normal
            ? 421.5
            : vehicle.batteryWh,
        voltageV: scenario == DemoScenario.critical
            ? 71.4
            : scenario == DemoScenario.normal
            ? 79.8
            : vehicle.voltageV,
        speedKmh: offline ? 0 : 28,
        currentA: offline ? 0 : 12.3,
        lastSeen: offline ? now.subtract(const Duration(minutes: 2)) : now,
        locationAt: offline ? now.subtract(const Duration(minutes: 2)) : now,
        isCritical: offline
            ? vehicle.isCritical
            : scenario == DemoScenario.critical,
      ),
    );
  }

  void advance(String deviceId) {
    final vehicle = state.where((v) => v.deviceId == deviceId).firstOrNull;
    if (vehicle == null || vehicle.technicianUid == null) return;
    final config = ref.read(monitorConfigProvider);
    final now = ref.read(demoClockProvider)();
    if (now.difference(vehicle.lastSeen).inSeconds > config.offlineSeconds) {
      return;
    }
    final next = vehicle.copyWith(
      batteryWh: vehicle.batteryWh + config.fallbackWhPerKm,
      distanceKm: vehicle.distanceKm + 1,
      lastSeen: now,
      locationAt: now,
    );
    final soc = const SocCalculator().fromEnergy(
      batteryWh: next.batteryWh,
      mpptWh: next.mpptWh,
      config: config,
    );
    _replace(
      next.copyWith(
        isCritical: const EnergyStateEvaluator().evaluate(
          wasCritical: vehicle.isCritical,
          socPercent: soc,
          rangeKm: soc / 100 * config.usableCapacityWh / config.fallbackWhPerKm,
          isStale: false,
          config: config,
        ),
      ),
    );
  }

  bool releaseOrphan(String deviceId) {
    final user = ref.read(authControllerProvider).user;
    final vehicle = state.where((v) => v.deviceId == deviceId).firstOrNull;
    if (user?.role != UserRole.operator ||
        vehicle == null ||
        vehicle.technicianUid == null ||
        ref.read(demoClockProvider)().difference(vehicle.locationAt) <=
            const Duration(minutes: 60)) {
      return false;
    }
    release(deviceId);
    return true;
  }

  void _replace(VehicleSnapshot vehicle) => state = List.unmodifiable(
    state.map((v) => v.deviceId == vehicle.deviceId ? vehicle : v),
  );
}

final fleetControllerProvider =
    NotifierProvider<FleetController, List<VehicleSnapshot>>(
      FleetController.new,
    );
