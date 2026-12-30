import 'package:flex_e_monitor/features/auth/application/auth_controller.dart';
import 'package:flex_e_monitor/features/auth/data/demo_auth_repository.dart';
import 'package:flex_e_monitor/features/auth/domain/app_user.dart';
import 'package:flex_e_monitor/features/fleet/application/fleet_controller.dart';
import 'package:flex_e_monitor/features/fleet/data/demo_fleet_repository.dart';
import 'package:flex_e_monitor/features/fleet/domain/fleet_repository.dart';
import 'package:flex_e_monitor/features/history/application/history_controller.dart';
import 'package:flex_e_monitor/features/notification/application/notification_controller.dart';
import 'package:flex_e_monitor/features/session/application/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockFleetRepository extends Mock implements FleetRepository {}

void main() {
  late ProviderContainer container;
  late DateTime now;
  setUp(() {
    now = DateTime(2026, 11, 9, 9);
    final auth = MockAuthRepository();
    final fleet = MockFleetRepository();
    when(() => auth.signIn('teknisi@flexe.demo', 'flexe123')).thenAnswer(
      (_) async => AuthResult.success(DemoAuthRepository.users.first),
    );
    when(
      () => fleet.initialVehicles(any()),
    ).thenAnswer((_) => DemoFleetRepository().initialVehicles(now));
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        fleetRepositoryProvider.overrideWithValue(fleet),
        demoClockProvider.overrideWithValue(() => now),
      ],
    );
  });
  tearDown(() => container.dispose());

  Future<void> login() => container
      .read(authControllerProvider.notifier)
      .login('teknisi@flexe.demo', 'flexe123');

  test('menolak izin dan kendaraan terpakai tanpa membuat sesi', () async {
    await login();
    final controller = container.read(sessionControllerProvider.notifier);
    await controller.start('flexe-01', locationConsent: false);
    expect(
      container.read(sessionControllerProvider).failure,
      SessionFailure.locationDenied,
    );
    await controller.start('flexe-02', locationConsent: true);
    expect(
      container.read(sessionControllerProvider).failure,
      SessionFailure.vehicleUnavailable,
    );
    expect(container.read(sessionControllerProvider).isActive, isFalse);
  });

  test(
    'satu sesi per teknisi, akhir sesi menyimpan riwayat dan melepas kendaraan',
    () async {
      await login();
      final session = container.read(sessionControllerProvider.notifier);
      await session.start('flexe-01', locationConsent: true);
      await session.start('flexe-04', locationConsent: true);
      expect(container.read(sessionControllerProvider).deviceId, 'flexe-01');
      expect(
        container.read(visibleUnitsProvider).single.vehicle.deviceId,
        'flexe-01',
      );
      await container
          .read(fleetControllerProvider.notifier)
          .advance('flexe-01');
      now = now.add(const Duration(minutes: 10));
      await session.end();
      await session.end();
      final trip = container.read(visibleTripsProvider).first;
      expect(trip.distanceKm, 1);
      expect(trip.energyOutWh, closeTo(36.5, .001));
      expect(
        trip.endedAt.difference(trip.startedAt),
        const Duration(minutes: 10),
      );
      expect(container.read(visibleTripsProvider).length, 3);
      expect(container.read(sessionControllerProvider).isActive, isFalse);
      expect(container.read(visibleUnitsProvider), isEmpty);
    },
  );

  test(
    'notifikasi sekali per transisi kritis dan ditunda saat usang',
    () async {
      await login();
      await container
          .read(sessionControllerProvider.notifier)
          .start('flexe-01', locationConsent: true);
      final subscription = container.listen(
        notificationControllerProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final fleet = container.read(fleetControllerProvider.notifier);
      await fleet.simulate('flexe-01', DemoScenario.critical);
      container.read(visibleUnitsProvider);
      expect(container.read(notificationControllerProvider).length, 1);
      await fleet.advance('flexe-01');
      container.read(visibleUnitsProvider);
      expect(container.read(notificationControllerProvider).length, 1);
      await fleet.simulate('flexe-01', DemoScenario.normal);
      container.read(visibleUnitsProvider);
      await fleet.simulate('flexe-01', DemoScenario.critical);
      container.read(visibleUnitsProvider);
      expect(container.read(notificationControllerProvider).length, 2);
      now = now.add(const Duration(seconds: 31));
      container.invalidate(unitViewsProvider);
      expect(container.read(visibleUnitsProvider).single.isStale, isTrue);
      expect(container.read(notificationControllerProvider).length, 2);
    },
  );
}
