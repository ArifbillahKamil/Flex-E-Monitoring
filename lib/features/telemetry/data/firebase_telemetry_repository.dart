import 'package:firebase_database/firebase_database.dart';

import '../domain/telemetry_repository.dart';

class FirebaseTelemetryRepository implements TelemetryRepository {
  const FirebaseTelemetryRepository(this.database);

  final FirebaseDatabase database;

  @override
  Stream<Object?> watchLatest(String deviceId) => database
      .ref('devices/$deviceId/latest')
      .onValue
      .map((event) => event.snapshot.value);

  @override
  Stream<bool> watchConnected() => database
      .ref('.info/connected')
      .onValue
      .map((event) => event.snapshot.value == true)
      .distinct();

  @override
  Future<List<StoredReading>> fetchSince(
    String deviceId,
    int afterSeconds,
  ) async {
    final result = await database
        .ref('devices/$deviceId/readings')
        .orderByKey()
        .startAfter(afterSeconds.toString())
        .limitToFirst(500)
        .get();
    return [
      for (final child in result.children)
        if (int.tryParse(child.key ?? '') case final int key)
          (keySeconds: key, payload: child.value),
    ];
  }
}
