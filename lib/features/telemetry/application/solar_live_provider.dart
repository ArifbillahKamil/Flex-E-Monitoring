import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/workspace_store.dart';
import '../../../core/time/epoch.dart';
import '../../management/application/monitor_config_provider.dart';
import '../domain/solar_live_repository.dart';
import '../domain/solar_live_sample.dart';
import '../domain/telemetry_sample.dart';

final solarLiveRepositoryProvider = Provider<SolarLiveRepository?>(
  (ref) => null,
);

enum SolarReadingStatus {
  example,
  waiting,
  fresh,
  stale,
  invalid,
  unreachable,
  denied,
  storageUnavailable,
}

typedef SolarReadingView = ({
  SolarReadingStatus status,
  SolarLiveSample? sample,
});

final solarLiveClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

final solarLiveProvider = StreamProvider.autoDispose<SolarReadingView>((ref) {
  final repository = ref.watch(solarLiveRepositoryProvider);
  if (repository == null) {
    return Stream.value((
      status: SolarReadingStatus.example,
      sample: SolarLiveSample(
        timestamp: fromEpochMilliseconds(1798196988402),
        panel: const EnergyReading(
          voltageV: 84.02,
          currentA: 1.94,
          powerW: 162.9,
          energyWh: 41,
        ),
        battery: const EnergyReading(
          voltageV: 13.49,
          currentA: 2.81,
          powerW: 37.9,
          energyWh: 14,
        ),
      ),
    ));
  }

  final now = ref.watch(solarLiveClockProvider);
  final timeout = Duration(
    seconds: ref.watch(monitorConfigProvider).offlineSeconds,
  );
  SolarLiveSample? lastSample = ref
      .read(workspaceControllerProvider)
      .sensorSamples
      .firstOrNull;
  final workspace = ref.read(workspaceControllerProvider.notifier);

  Future<SolarReadingView> read() async {
    try {
      final raw = await repository.readLatest();
      final sample = SolarLiveSample.parse(raw);
      if (sample == null) {
        return (
          status: raw == null
              ? SolarReadingStatus.waiting
              : SolarReadingStatus.invalid,
          sample: lastSample,
        );
      }
      final age = now().difference(sample.timestamp);
      final previous = lastSample;
      if (age < const Duration(minutes: -5) ||
          (previous != null && sample.timestamp.isBefore(previous.timestamp))) {
        return (status: SolarReadingStatus.invalid, sample: lastSample);
      }
      lastSample = sample;
      if (age > timeout) {
        return (status: SolarReadingStatus.stale, sample: sample);
      }
      if (ref.mounted && (sample.panel != null || sample.battery != null)) {
        final saved = await workspace.commit((data) {
          final previous = data.sensorSamples.firstOrNull;
          if (previous != null &&
              !sample.timestamp.isAfter(previous.timestamp)) {
            return data;
          }
          return data.copyWith(
            sensorSamples: [sample, ...data.sensorSamples.take(49)],
          );
        });
        if (!saved) {
          return (
            status: SolarReadingStatus.storageUnavailable,
            sample: sample,
          );
        }
      }
      return (status: SolarReadingStatus.fresh, sample: sample);
    } on SolarLiveReadFailure catch (failure) {
      return (
        status: switch (failure) {
          SolarLiveReadFailure.accessDenied => SolarReadingStatus.denied,
          SolarLiveReadFailure.invalidResponse => SolarReadingStatus.invalid,
          SolarLiveReadFailure.unavailable => SolarReadingStatus.unreachable,
        },
        sample: lastSample,
      );
    }
  }

  return (() async* {
    yield await read();
    yield* Stream<void>.periodic(
      const Duration(seconds: 5),
    ).asyncMap((_) => read());
  })();
});
