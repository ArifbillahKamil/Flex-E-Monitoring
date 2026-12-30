import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/epoch.dart';
import '../../battery/domain/soc_calculator.dart';
import '../../management/application/monitor_config_provider.dart';
import '../../notification/domain/energy_state_evaluator.dart';
import '../domain/telemetry_repository.dart';
import '../domain/telemetry_state.dart';

final telemetryRepositoryProvider = Provider<TelemetryRepository?>(
  (ref) => null,
);

typedef TelemetryView = ({
  TelemetryState data,
  bool isCritical,
  bool hasReadError,
});

final telemetryProvider = StreamProvider.autoDispose
    .family<TelemetryView, String>((ref, deviceId) {
      final repository = ref.watch(telemetryRepositoryProvider);
      if (repository == null) return const Stream.empty();

      final config = ref.watch(monitorConfigProvider);
      final timeout = Duration(seconds: config.offlineSeconds);
      final output = StreamController<TelemetryView>();
      var state = const TelemetryState();
      var isCritical = false;
      var hasReadError = false;
      var generation = 0;
      var connected = false;
      var catchingUp = false;
      final pending = <Object?>[];

      void emit() => output.add((
        data: state,
        isCritical: isCritical,
        hasReadError: hasReadError,
      ));

      void reportReadError(Object error, StackTrace stack) {
        if (hasReadError) return;
        hasReadError = true;
        emit();
      }

      void accept(Object? value) {
        final next = state.accept(value, deviceId: deviceId);
        if (identical(state, next) && !hasReadError) return;
        if (!identical(state.sample, next.sample) &&
            next.cycle != EnergyCycle.resetNotAtFull) {
          final sample = next.sample!;
          final soc = const SocCalculator().fromEnergy(
            batteryWh: sample.battery.energyWh,
            mpptWh: sample.mppt.energyWh,
            config: config,
          );
          isCritical = const EnergyStateEvaluator().evaluate(
            wasCritical: isCritical,
            socPercent: soc,
            rangeKm:
                soc / 100 * config.usableCapacityWh / config.fallbackWhPerKm,
            isStale: next.isStale(DateTime.now(), timeout),
            config: config,
          );
        }
        state = next;
        hasReadError = false;
        emit();
      }

      final latest = repository.watchLatest(deviceId).listen((value) {
        if (catchingUp) {
          // Only the most recent value is needed. The rest is in readings.
          pending
            ..clear()
            ..add(value);
        } else {
          accept(value);
        }
      }, onError: reportReadError);
      final connection = repository.watchConnected().listen((online) async {
        if (connected == online) return;
        connected = online;
        final attempt = ++generation;
        catchingUp = online && state.sample != null;
        if (!catchingUp) {
          pending.clear();
          return;
        }
        var cursor = toEpochSeconds(state.sample!.measuredAt);
        try {
          while (!output.isClosed && attempt == generation) {
            final page = await repository.fetchSince(deviceId, cursor);
            if (output.isClosed || attempt != generation) return;
            for (final reading in page) {
              accept(reading.payload);
            }
            final last = page.lastOrNull;
            if (page.length < 500 ||
                last == null ||
                last.keySeconds <= cursor) {
              break;
            }
            cursor = last.keySeconds;
          }
        } catch (error, stack) {
          if (!output.isClosed && attempt == generation) {
            reportReadError(error, stack);
          }
        } finally {
          if (!output.isClosed && attempt == generation) {
            catchingUp = false;
            for (final value in pending) {
              accept(value);
            }
            pending.clear();
          }
        }
      }, onError: reportReadError);

      ref.onDispose(() {
        unawaited(latest.cancel());
        unawaited(connection.cancel());
        unawaited(output.close());
      });
      return output.stream;
    });
