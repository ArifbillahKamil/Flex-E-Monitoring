import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/workspace_store.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/app_user.dart';
import '../../telemetry/domain/solar_live_sample.dart';

List<SolarLiveSample> parseSensorBenchTest(String source) {
  final records = jsonDecode(source);
  if (records is! List<Object?> || records.isEmpty) {
    throw const FormatException('Invalid Elektro bench test');
  }
  return List.unmodifiable(
    records.map((record) {
      final sample = SolarLiveSample.parse(record);
      if (sample == null || sample.panel == null || sample.battery == null) {
        throw const FormatException('Invalid Elektro bench test sample');
      }
      return sample;
    }),
  );
}

final sensorBenchTestProvider = Provider<List<SolarLiveSample>>(
  (ref) => const [],
);

final sensorHistoryProvider = Provider<List<SolarLiveSample>>((ref) {
  if (ref.watch(authControllerProvider.select((auth) => auth.user?.role)) !=
      UserRole.operator) {
    return const [];
  }
  return ref.watch(
    workspaceControllerProvider.select((data) => data.sensorSamples),
  );
});
