import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConstants {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Otomatis menggunakan 10.0.2.2:8084 di Android Emulator dan localhost:8084 di Desktop/iOS,
  /// atau gunakan `--dart-define=API_BASE_URL=http://192.168.x.x:8084/api/v1` untuk HP fisik.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8084/api/v1';
    }
    return 'http://localhost:8084/api/v1';
  }

  // Storage Keys
  static const String keyToken = 'auth_token';
  static const String keyUser = 'user_data';
  static const String keyPlacement = 'placement_data';
  static const String keyDeviceId = 'device_uuid';

  // Geofence & Location Thresholds
  static const double defaultRadiusToleranceMeters = 300.0;
  static const double maxGpsAccuracyMeters = 50.0;
}
