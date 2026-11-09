import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../fleet/application/fleet_controller.dart';
import '../../../shared/models/vehicle_snapshot.dart';

class EnergyAlert {
  const EnergyAlert({
    required this.deviceId,
    required this.name,
    required this.socPercent,
    required this.rangeKm,
    required this.createdAt,
  });
  final String deviceId;
  final String name;
  final double socPercent;
  final double rangeKm;
  final DateTime createdAt;
}

class NotificationController extends Notifier<List<EnergyAlert>> {
  @override
  List<EnergyAlert> build() {
    ref.listen(visibleUnitsProvider, (previous, next) {
      for (final unit in next) {
        final wasCritical =
            previous?.any(
              (u) =>
                  u.vehicle.deviceId == unit.vehicle.deviceId &&
                  u.status == UnitStatus.critical,
            ) ??
            false;
        if (unit.status == UnitStatus.critical &&
            !unit.isStale &&
            !wasCritical) {
          state = List.unmodifiable(
            [
              EnergyAlert(
                deviceId: unit.vehicle.deviceId,
                name: unit.vehicle.name,
                socPercent: unit.socPercent,
                rangeKm: unit.rangeKm,
                createdAt: ref.read(demoClockProvider)(),
              ),
              ...state,
            ].take(50),
          );
        }
      }
    });
    return const [];
  }

  void clear() => state = const [];
}

final notificationControllerProvider =
    NotifierProvider<NotificationController, List<EnergyAlert>>(
      NotificationController.new,
    );
