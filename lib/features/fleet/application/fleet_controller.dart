import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/workspace_store.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../battery/domain/soc_calculator.dart';
import '../../management/application/monitor_config_provider.dart';
import '../../notification/domain/energy_state_evaluator.dart';
import '../../telemetry/application/telemetry_provider.dart';
import '../../telemetry/domain/telemetry_state.dart';
import '../data/demo_fleet_repository.dart';
import '../domain/fleet_repository.dart';

export '../../management/application/monitor_config_provider.dart';

final fleetRepositoryProvider = Provider<FleetRepository>(
  (ref) => DemoFleetRepository(),
);
final demoClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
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
    this.usesEmulator = false,
    this.hasEnergy = true,
    this.hasEstimate = true,
    this.telemetryOffline = false,
    this.telemetryError = false,
    this.invalidTelemetry = false,
    this.timestampEstimated = false,
    this.energyIsCritical = false,
  });
  final VehicleSnapshot vehicle;
  final double socPercent;
  final double rangeKm;
  final UnitStatus status;
  final bool isStale;
  final bool locationIsStale;
  final bool usesEmulator;
  final bool hasEnergy;
  final bool hasEstimate;
  final bool telemetryOffline;
  final bool telemetryError;
  final bool invalidTelemetry;
  final bool timestampEstimated;
  final bool energyIsCritical;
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
        energyIsCritical: critical,
        locationIsStale:
            now.difference(vehicle.locationAt).inSeconds >
            config.offlineSeconds,
      );
    }),
  );
});

final visibleUnitsProvider = Provider<List<UnitView>>((ref) {
  final user = ref.watch(authControllerProvider).user;
  if (user == null) return const [];
  final all = ref.watch(unitViewsProvider);
  final units = user.role == UserRole.operator
      ? all
      : all.where((u) => u.vehicle.technicianUid == user.uid);
  if (ref.watch(telemetryRepositoryProvider) == null) {
    return List.unmodifiable(units);
  }
  final config = ref.watch(monitorConfigProvider);
  final timeout = Duration(seconds: config.offlineSeconds);
  final now = ref.watch(demoClockProvider)();
  return List.unmodifiable(
    units.map((unit) {
      final response = ref.watch(telemetryProvider(unit.vehicle.deviceId));
      final telemetry = response.value?.data ?? const TelemetryState();
      final sample = telemetry.sample;
      final vehicle = sample == null
          ? unit.vehicle
          : unit.vehicle.copyWith(
              voltageV: sample.battery.voltageV,
              currentA: sample.battery.currentA,
              batteryPowerW: sample.battery.powerW,
              batteryWh: sample.battery.energyWh,
              mpptVoltageV: sample.mppt.voltageV,
              mpptCurrentA: sample.mppt.currentA,
              mpptPowerW: sample.mppt.powerW,
              mpptWh: sample.mppt.energyWh,
              lastSeen: sample.receivedAt.toLocal(),
            );
      final hasEstimate =
          sample != null && telemetry.cycle != EnergyCycle.resetNotAtFull;
      final soc = hasEstimate
          ? const SocCalculator().fromEnergy(
              batteryWh: vehicle.batteryWh,
              mpptWh: vehicle.mpptWh,
              config: config,
            )
          : 0.0;
      final offline = telemetry.isOffline(now, timeout);
      final stale = telemetry.isStale(now, timeout);
      return UnitView(
        vehicle: vehicle,
        socPercent: soc,
        rangeKm: soc / 100 * config.usableCapacityWh / config.fallbackWhPerKm,
        status: offline
            ? UnitStatus.offline
            : hasEstimate && response.value?.isCritical == true
            ? UnitStatus.critical
            : vehicle.technicianUid != null
            ? UnitStatus.active
            : UnitStatus.idle,
        isStale: stale,
        locationIsStale: unit.locationIsStale,
        usesEmulator: true,
        hasEnergy: sample != null,
        hasEstimate: hasEstimate,
        telemetryOffline: offline,
        telemetryError:
            response.hasError || response.value?.hasReadError == true,
        invalidTelemetry: telemetry.hasInvalidData,
        timestampEstimated: sample?.timestampEstimated ?? false,
        energyIsCritical: hasEstimate && response.value?.isCritical == true,
      );
    }),
  );
});

enum DemoScenario { normal, critical, offline }

class FleetController extends Notifier<List<VehicleSnapshot>> {
  @override
  List<VehicleSnapshot> build() =>
      ref.watch(workspaceControllerProvider.select((data) => data.vehicles)) ??
      List.unmodifiable(
        ref
            .watch(fleetRepositoryProvider)
            .initialVehicles(ref.watch(demoClockProvider)()),
      );

  Future<bool> simulate(String deviceId, DemoScenario scenario) =>
      _updateVehicle(deviceId, (vehicle) {
        if (vehicle.technicianUid == null) return vehicle;
        final now = ref.read(demoClockProvider)();
        final offline = scenario == DemoScenario.offline;
        return vehicle.copyWith(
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
        );
      });

  Future<bool> advance(String deviceId) => _updateVehicle(deviceId, (vehicle) {
    if (vehicle.technicianUid == null) return vehicle;
    final config = ref.read(monitorConfigProvider);
    final now = ref.read(demoClockProvider)();
    if (now.difference(vehicle.lastSeen).inSeconds > config.offlineSeconds) {
      return vehicle;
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
    return next.copyWith(
      isCritical: const EnergyStateEvaluator().evaluate(
        wasCritical: vehicle.isCritical,
        socPercent: soc,
        rangeKm: soc / 100 * config.usableCapacityWh / config.fallbackWhPerKm,
        isStale: false,
        config: config,
      ),
    );
  });

  Future<bool> releaseOrphan(String deviceId) =>
      _updateVehicle(deviceId, (vehicle) {
        final user = ref.read(authControllerProvider).user;
        if (user?.role != UserRole.operator ||
            vehicle.technicianUid == null ||
            ref.read(demoClockProvider)().difference(vehicle.locationAt) <=
                const Duration(minutes: 60)) {
          return vehicle;
        }
        return vehicle.copyWith(release: true, speedKmh: 0, currentA: 0);
      }, clearAssignment: true);

  Future<bool> _updateVehicle(
    String id,
    VehicleSnapshot Function(VehicleSnapshot) update, {
    bool clearAssignment = false,
  }) => ref.read(workspaceControllerProvider.notifier).commit((data) {
    final vehicles = data.vehicles ?? state;
    final index = vehicles.indexWhere((vehicle) => vehicle.deviceId == id);
    if (index < 0) return data;
    final updated = update(vehicles[index]);
    if (identical(updated, vehicles[index])) return data;
    return data.copyWith(
      vehicles: [...vehicles]..[index] = updated,
      clearSession: clearAssignment && data.activeSession?.deviceId == id,
    );
  });
}

final fleetControllerProvider =
    NotifierProvider<FleetController, List<VehicleSnapshot>>(
      FleetController.new,
    );
