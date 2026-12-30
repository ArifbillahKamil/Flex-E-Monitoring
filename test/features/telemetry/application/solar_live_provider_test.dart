import 'package:flex_e_monitor/features/telemetry/application/solar_live_provider.dart';
import 'package:flex_e_monitor/core/storage/workspace_store.dart';
import 'package:flex_e_monitor/features/telemetry/domain/solar_live_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../domain/solar_live_sample_test.dart' show firmwarePayload;

class MockSolarLiveRepository extends Mock implements SolarLiveRepository {}

void main() {
  testWidgets('membedakan data usang, pembaruan, dan kegagalan baca', (
    tester,
  ) async {
    final repository = MockSolarLiveRepository();
    final timestamp = DateTime.utc(2026, 12, 25, 12);
    var now = timestamp.add(const Duration(seconds: 35));
    Object? raw = firmwarePayload()
      ..['timestamp'] = timestamp.millisecondsSinceEpoch;
    when(repository.readLatest).thenAnswer((_) async {
      final response = raw;
      if (response is SolarLiveReadFailure) throw response;
      return response;
    });
    final container = ProviderContainer.test(
      overrides: [
        solarLiveRepositoryProvider.overrideWithValue(repository),
        solarLiveClockProvider.overrideWithValue(() => now),
      ],
    );
    final subscription = container.listen(solarLiveProvider, (_, _) {});
    await tester.pump();
    expect(
      container.read(solarLiveProvider).requireValue.status,
      SolarReadingStatus.stale,
    );

    raw = firmwarePayload()
      ..['timestamp'] = now.millisecondsSinceEpoch
      ..['panel'] = {'ok': false};
    await tester.pump(const Duration(seconds: 5));
    final latest = container.read(solarLiveProvider).requireValue;
    expect(latest.status, SolarReadingStatus.fresh);
    expect(latest.sample!.panel, isNull);
    expect(latest.sample!.battery!.voltageV, 76.4);
    expect(container.read(workspaceControllerProvider).sensorSamples, [
      latest.sample,
    ]);

    raw = firmwarePayload()..['timestamp'] = timestamp.millisecondsSinceEpoch;
    await tester.pump(const Duration(seconds: 5));
    final invalid = container.read(solarLiveProvider).requireValue;
    expect(invalid.status, SolarReadingStatus.invalid);
    expect(invalid.sample, same(latest.sample));

    raw = SolarLiveReadFailure.accessDenied;
    await tester.pump(const Duration(seconds: 5));
    expect(
      container.read(solarLiveProvider).requireValue.status,
      SolarReadingStatus.denied,
    );

    now = now.add(const Duration(seconds: 35));
    raw = firmwarePayload()
      ..['timestamp'] = latest.sample!.timestamp.millisecondsSinceEpoch;
    await tester.pump(const Duration(seconds: 5));
    expect(
      container.read(solarLiveProvider).requireValue.status,
      SolarReadingStatus.stale,
    );
    expect(container.read(workspaceControllerProvider).sensorSamples, [
      latest.sample,
    ]);

    subscription.close();
    container.dispose();
    await tester.pump();
  });
}
