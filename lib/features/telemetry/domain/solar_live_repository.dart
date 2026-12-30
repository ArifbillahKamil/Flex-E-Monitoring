abstract interface class SolarLiveRepository {
  Future<Object?> readLatest();
}

enum SolarLiveReadFailure implements Exception {
  unavailable,
  accessDenied,
  invalidResponse,
}
