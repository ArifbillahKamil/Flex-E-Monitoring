import 'dart:async';

import 'package:flex_e_monitor/features/telemetry/application/telemetry_provider.dart';
import 'package:flex_e_monitor/features/telemetry/domain/telemetry_repository.dart';
import 'package:flex_e_monitor/features/telemetry/domain/telemetry_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../domain/telemetry_test.dart' show deviceId, payload, received;

class MockTelemetryRepository extends Mock implements TelemetryRepository {}

void main() {
  test('memproses riwayat sebelum latest saat koneksi pulih', () async {
    final latest = StreamController<Object?>();
    final connected = StreamController<bool>();
    final missed = Completer<List<StoredReading>>();
    final initialCursor = received.millisecondsSinceEpoch ~/ 1000 - 2;
    final repository = MockTelemetryRepository();
    when(
      () => repository.watchLatest(deviceId),
    ).thenAnswer((_) => latest.stream);
    when(repository.watchConnected).thenAnswer((_) => connected.stream);
    when(
      () => repository.fetchSince(deviceId, initialCursor),
    ).thenAnswer((_) => missed.future);
    final container = ProviderContainer.test(
      overrides: [telemetryRepositoryProvider.overrideWithValue(repository)],
    );
    final provider = telemetryProvider(deviceId);
    final listener = container.listen(provider, (_, _) {});
    addTearDown(() async {
      listener.close();
      await latest.close();
      await connected.close();
    });

    connected.add(true);
    latest.add(payload());
    await container.read(provider.future);
    connected.add(false);
    connected.add(true);
    await Future<void>.delayed(Duration.zero);
    latest.add(payload(offsetSeconds: 15, batteryWh: 450));
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(provider).requireValue.data.sample!.battery.energyWh,
      400,
    );
    missed.complete([
      (
        keySeconds: initialCursor + 5,
        payload: payload(offsetSeconds: 5, batteryWh: 0, voltage: 82.9),
      ),
      (
        keySeconds: initialCursor + 10,
        payload: payload(offsetSeconds: 10, batteryWh: 250),
      ),
    ]);
    await Future<void>.delayed(Duration.zero);

    final state = container.read(provider).requireValue.data;
    expect(state.sample!.battery.energyWh, 450);
    expect(state.cycle, EnergyCycle.resetNotAtFull);
    verify(() => repository.fetchSince(deviceId, initialCursor)).called(1);
  });
}
