import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/vehicle_snapshot.dart';
import '../../../core/storage/workspace_store.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../fleet/application/fleet_controller.dart';
import '../../history/domain/trip.dart';
import '../domain/active_session.dart';

enum SessionFailure { locationDenied, vehicleUnavailable, storageUnavailable }

class SessionState {
  const SessionState({
    this.deviceId,
    this.startedAt,
    this.startBatteryWh = 0,
    this.startSoc = 0,
    this.failure,
    this.isSaving = false,
  });
  final String? deviceId;
  final DateTime? startedAt;
  final double startBatteryWh;
  final double startSoc;
  final SessionFailure? failure;
  final bool isSaving;
  bool get isActive => deviceId != null;

  SessionState updating({bool isSaving = false, SessionFailure? failure}) =>
      SessionState(
        deviceId: deviceId,
        startedAt: startedAt,
        startBatteryWh: startBatteryWh,
        startSoc: startSoc,
        isSaving: isSaving,
        failure: failure,
      );
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    final session = ref.watch(
      workspaceControllerProvider.select((data) => data.activeSession),
    );
    final user = ref.watch(authControllerProvider.select((auth) => auth.user));
    if (session == null || session.uid != user?.uid) {
      return const SessionState();
    }
    return SessionState(
      deviceId: session.deviceId,
      startedAt: session.startedAt,
      startBatteryWh: session.startBatteryWh,
      startSoc: session.startSoc,
    );
  }

  Future<void> start(String deviceId, {required bool locationConsent}) async {
    if (state.isActive || state.isSaving) return;
    final user = ref.read(authControllerProvider).user;
    if (user == null || user.role != UserRole.teknisi) return;
    if (!locationConsent) {
      state = const SessionState(failure: SessionFailure.locationDenied);
      return;
    }
    final current = ref.read(unitViewsProvider);
    final unit = current
        .where((view) => view.vehicle.deviceId == deviceId)
        .firstOrNull;
    if (unit == null ||
        unit.vehicle.technicianUid != null ||
        current.any((view) => view.vehicle.technicianUid == user.uid)) {
      state = const SessionState(failure: SessionFailure.vehicleUnavailable);
      return;
    }
    final now = ref.read(demoClockProvider)();
    state = state.updating(isSaving: true);
    final saved = await ref
        .read(workspaceControllerProvider.notifier)
        .commit(
          (data) => data.copyWith(
            activeSession: ActiveSession(
              uid: user.uid,
              deviceId: deviceId,
              startedAt: now,
              startBatteryWh: unit.vehicle.batteryWh,
              startSoc: unit.socPercent,
            ),
            vehicles: [
              for (final vehicle
                  in data.vehicles ?? ref.read(fleetControllerProvider))
                if (vehicle.deviceId == deviceId)
                  vehicle.copyWith(
                    technicianUid: user.uid,
                    technicianName: user.name,
                    speedKmh: 0,
                    distanceKm: 0,
                    lastSeen: now,
                    locationAt: now,
                  )
                else
                  vehicle,
            ],
          ),
        );
    if (!saved && ref.mounted) {
      state = state.updating(failure: SessionFailure.storageUnavailable);
    }
  }

  Future<bool> end() async {
    if (state.isSaving) return false;
    final deviceId = state.deviceId;
    final user = ref.read(authControllerProvider).user;
    if (deviceId == null || user == null) return true;
    final session = state;
    state = state.updating(isSaving: true);
    final saved = await ref.read(workspaceControllerProvider.notifier).commit((
      data,
    ) {
      if (data.activeSession?.startedAt != session.startedAt) return data;
      final List<VehicleSnapshot> vehicles =
          data.vehicles ?? ref.read(fleetControllerProvider);
      final unit = ref
          .read(unitViewsProvider)
          .firstWhere((view) => view.vehicle.deviceId == deviceId);
      final endedAt = ref.read(demoClockProvider)();
      return data.copyWith(
        trips: [
          Trip(
            id: 'trip-${session.startedAt!.microsecondsSinceEpoch}-$deviceId',
            uid: user.uid,
            technicianName: user.name,
            deviceId: deviceId,
            startedAt: session.startedAt!,
            endedAt: endedAt,
            distanceKm: unit.vehicle.distanceKm,
            energyOutWh: (unit.vehicle.batteryWh - session.startBatteryWh)
                .clamp(0, double.infinity),
            socStartPercent: session.startSoc,
            socEndPercent: unit.socPercent,
          ),
          ...data.trips,
        ],
        vehicles: [
          for (final vehicle in vehicles)
            if (vehicle.deviceId == deviceId)
              vehicle.copyWith(release: true, speedKmh: 0, currentA: 0)
            else
              vehicle,
        ],
        clearSession: true,
      );
    });
    if (!saved && ref.mounted) {
      state = state.updating(failure: SessionFailure.storageUnavailable);
    }
    return saved;
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);
