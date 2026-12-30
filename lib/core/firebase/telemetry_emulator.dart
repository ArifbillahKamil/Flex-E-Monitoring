import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../features/telemetry/data/firebase_telemetry_repository.dart';

Future<FirebaseTelemetryRepository> connectTelemetryEmulator() async {
  const project = 'demo-flexe-telemetry';
  const namespace = '$project-default-rtdb';
  final app = await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'emulator-only',
      appId: '1:1234567890:android:1234567890abc123',
      messagingSenderId: '1234567890',
      projectId: project,
      databaseURL: 'https://$namespace.firebaseio.com',
    ),
  );
  final database = FirebaseDatabase.instanceFor(app: app);
  database.useDatabaseEmulator('localhost', 9000);
  return FirebaseTelemetryRepository(database);
}
