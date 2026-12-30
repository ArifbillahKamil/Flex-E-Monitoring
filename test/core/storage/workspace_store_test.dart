import 'dart:io';

import 'package:flex_e_monitor/core/storage/workspace_store.dart';
import 'package:flex_e_monitor/features/auth/application/auth_controller.dart';
import 'package:flex_e_monitor/features/fleet/application/fleet_controller.dart';
import 'package:flex_e_monitor/features/history/application/history_controller.dart';
import 'package:flex_e_monitor/features/history/application/sensor_history_provider.dart';
import 'package:flex_e_monitor/features/session/application/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'login, sesi aktif, jarak dan riwayat pulih dari berkas lokal',
    () async {
      final directory = await Directory.systemTemp.createTemp('flexe-test-');
      addTearDown(() => directory.delete(recursive: true));
      var now = DateTime(2026, 12, 29, 19, 9);

      Future<ProviderContainer> reopen() async => ProviderContainer(
        overrides: [
          workspaceStoreProvider.overrideWithValue(
            await WorkspaceStore.open(directory),
          ),
          demoClockProvider.overrideWithValue(() => now),
        ],
      );

      final beforeExit = await reopen();
      await beforeExit
          .read(authControllerProvider.notifier)
          .login('teknisi@flexe.demo', 'flexe123');
      await beforeExit
          .read(sessionControllerProvider.notifier)
          .start('flexe-01', locationConsent: true);
      final fleet = beforeExit.read(fleetControllerProvider.notifier);
      await Future.wait([fleet.advance('flexe-01'), fleet.advance('flexe-01')]);
      beforeExit.dispose();

      now = now.add(const Duration(minutes: 2));
      final resumed = await reopen();
      expect(resumed.read(authControllerProvider).user?.uid, 'demo-technician');
      expect(resumed.read(sessionControllerProvider).deviceId, 'flexe-01');
      expect(resumed.read(visibleUnitsProvider).single.vehicle.distanceKm, 2);
      expect(
        await resumed.read(sessionControllerProvider.notifier).end(),
        isTrue,
      );
      expect(
        await resumed.read(authControllerProvider.notifier).logout(),
        isTrue,
      );
      resumed.dispose();

      final afterLogout = await reopen();
      addTearDown(afterLogout.dispose);
      expect(afterLogout.read(authControllerProvider).user, isNull);
      expect(afterLogout.read(sessionControllerProvider).isActive, isFalse);
      await afterLogout
          .read(authControllerProvider.notifier)
          .login('operator@flexe.demo', 'flexe123');
      final trip = afterLogout.read(visibleTripsProvider).first;
      expect(trip.distanceKm, 2);
      expect(trip.energyOutWh, closeTo(73, 0.001));
      expect(
        trip.endedAt.difference(trip.startedAt),
        const Duration(minutes: 2),
      );
      expect(
        afterLogout.read(visibleUnitsProvider).first.vehicle.technicianUid,
        isNull,
      );
    },
  );

  test('arsip uji Elektro berisi enam sampel dari kedua kanal', () async {
    final asset = File('assets/elektro/two_sensors_no_load.json');
    final samples = parseSensorBenchTest(await asset.readAsString());
    expect(samples, hasLength(6));
    expect(
      samples.first.timestamp.toUtc(),
      DateTime.utc(2026, 12, 29, 12, 9, 18, 555),
    );
    expect(samples.last.panel?.currentA, 0);
    expect(samples.last.battery?.currentA, .02);
    expect(() => parseSensorBenchTest('[]'), throwsFormatException);
  });
}
