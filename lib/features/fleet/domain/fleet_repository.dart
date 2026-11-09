import '../../../shared/models/vehicle_snapshot.dart';

abstract interface class FleetRepository {
  List<VehicleSnapshot> initialVehicles(DateTime now);
}
