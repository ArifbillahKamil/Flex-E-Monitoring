import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../fleet/application/fleet_controller.dart';
import '../../history/application/history_controller.dart';
import '../../history/domain/trip.dart';

enum SessionFailure { locationDenied, vehicleUnavailable }

class SessionState {
  const SessionState({
    this.deviceId,
    this.startedAt,
    this.startBatteryWh = 0,
    this.startSoc = 0,
    this.failure,
  });
  final String? deviceId;
  final DateTime? startedAt;
  final double startBatteryWh;
  final double startSoc;
  final SessionFailure? failure;
  bool get isActive => deviceId != null;
}

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  void start(String deviceId, {required bool locationConsent}) {
    if (state.isActive) return;
    final user = ref.read(authControllerProvider).user;
    if (user == null || user.role != UserRole.teknisi) return;
    if (!locationConsent) {
      state = const SessionState(failure: SessionFailure.locationDenied);
      return;
    }
    if (!ref
        .read(fleetControllerProvider.notifier)
        .claim(deviceId, user.uid, user.name)) {
      state = const SessionState(failure: SessionFailure.vehicleUnavailable);
      return;
    }
    final unit = ref
        .read(unitViewsProvider)
        .firstWhere((u) => u.vehicle.deviceId == deviceId);
    state = SessionState(
      deviceId: deviceId,
      startedAt: ref.read(demoClockProvider)(),
      startBatteryWh: unit.vehicle.batteryWh,
      startSoc: unit.socPercent,
    );
  }

  void end() {
    final deviceId = state.deviceId;
    final user = ref.read(authControllerProvider).user;
    if (deviceId == null || user == null) return;
    final unit = ref
        .read(unitViewsProvider)
        .firstWhere((u) => u.vehicle.deviceId == deviceId);
    final now = ref.read(demoClockProvider)();
    ref
        .read(historyControllerProvider.notifier)
        .add(
          Trip(
            id: 'trip-${now.microsecondsSinceEpoch}',
            uid: user.uid,
            technicianName: user.name,
            deviceId: deviceId,
            startedAt: state.startedAt!,
            endedAt: now,
            distanceKm: unit.vehicle.distanceKm,
            energyOutWh: (unit.vehicle.batteryWh - state.startBatteryWh).clamp(
              0,
              double.infinity,
            ),
            socStartPercent: state.startSoc,
            socEndPercent: unit.socPercent,
          ),
        );
    ref.read(fleetControllerProvider.notifier).release(deviceId);
    state = const SessionState();
  }
}

final sessionControllerProvider =
    NotifierProvider<SessionController, SessionState>(SessionController.new);
