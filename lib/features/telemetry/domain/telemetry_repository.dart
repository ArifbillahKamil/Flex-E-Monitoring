typedef StoredReading = ({int keySeconds, Object? payload});

abstract interface class TelemetryRepository {
  Stream<Object?> watchLatest(String deviceId);

  Stream<bool> watchConnected();

  /// Ordered, exclusive cursor on the firmware's epoch-second reading keys.
  Future<List<StoredReading>> fetchSince(String deviceId, int afterSeconds);
}
