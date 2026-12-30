import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/solar_live_repository.dart';

class FirebaseSolarLiveRepository implements SolarLiveRepository {
  const FirebaseSolarLiveRepository();

  static final _endpoint = Uri.https(
    'monitoring-panel-dc5ba-default-rtdb.asia-southeast1.firebasedatabase.app',
    '/solar/live.json',
    {'timeout': '5s'},
  );

  @override
  Future<Object?> readLatest() async {
    final client = HttpClient();
    try {
      return await _read(client).timeout(const Duration(seconds: 8));
    } on FormatException {
      throw SolarLiveReadFailure.invalidResponse;
    } on IOException {
      throw SolarLiveReadFailure.unavailable;
    } on TimeoutException {
      throw SolarLiveReadFailure.unavailable;
    } finally {
      client.close(force: true);
    }
  }

  Future<Object?> _read(HttpClient client) async {
    final request = await client.getUrl(_endpoint);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    final response = await request.close();
    switch (response.statusCode) {
      case HttpStatus.ok:
        return jsonDecode(await response.transform(utf8.decoder).join());
      case HttpStatus.unauthorized:
      case HttpStatus.forbidden:
        throw SolarLiveReadFailure.accessDenied;
      default:
        throw SolarLiveReadFailure.unavailable;
    }
  }
}
