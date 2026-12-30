import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/storage/workspace_store.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../fleet/application/fleet_controller.dart';
import '../data/demo_trip_repository.dart';
import '../domain/trip.dart';

final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => DemoTripRepository(),
);

class HistoryController extends Notifier<List<Trip>> {
  @override
  List<Trip> build() => List.unmodifiable([
    ...ref.watch(workspaceControllerProvider.select((data) => data.trips)),
    ...ref
        .watch(tripRepositoryProvider)
        .initialTrips(ref.watch(demoClockProvider)()),
  ]);
}

final historyControllerProvider =
    NotifierProvider<HistoryController, List<Trip>>(HistoryController.new);
final visibleTripsProvider = Provider<List<Trip>>((ref) {
  final user = ref.watch(authControllerProvider).user;
  final trips = ref.watch(historyControllerProvider);
  return List.unmodifiable(
    trips.where(
      (trip) =>
          user != null &&
          (user.role == UserRole.operator || trip.uid == user.uid),
    ),
  );
});
