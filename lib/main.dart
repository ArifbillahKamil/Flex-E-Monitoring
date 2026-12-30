import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'core/app.dart';
import 'core/firebase/telemetry_emulator.dart';
import 'core/storage/workspace_store.dart';
import 'features/history/application/sensor_history_provider.dart';
import 'features/telemetry/application/solar_live_provider.dart';
import 'features/telemetry/application/telemetry_provider.dart';
import 'features/telemetry/data/firebase_solar_live_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const emulatorEnabled = bool.fromEnvironment('TELEMETRY_EMULATOR');
  final mobile =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  try {
    final store = mobile
        ? await WorkspaceStore.open(await getApplicationSupportDirectory())
        : WorkspaceStore.inMemory();
    final benchTest = parseSensorBenchTest(
      await rootBundle.loadString('assets/elektro/two_sensors_no_load.json'),
    );
    final emulatorRepository =
        kDebugMode &&
            emulatorEnabled &&
            mobile &&
            defaultTargetPlatform == TargetPlatform.android
        ? await connectTelemetryEmulator()
        : null;
    runApp(
      ProviderScope(
        overrides: [
          workspaceStoreProvider.overrideWithValue(store),
          sensorBenchTestProvider.overrideWithValue(benchTest),
          if (mobile && emulatorRepository == null)
            solarLiveRepositoryProvider.overrideWithValue(
              const FirebaseSolarLiveRepository(),
            ),
          if (emulatorRepository != null)
            telemetryRepositoryProvider.overrideWithValue(emulatorRepository),
        ],
        child: const FlexEMonitorApp(),
      ),
    );
  } on Exception {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Data Flex-E belum bisa dibuka. Periksa penyimpanan perangkat dan coba lagi.',
                    textAlign: TextAlign.center,
                  ),
                  TextButton(onPressed: main, child: const Text('Coba lagi')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
