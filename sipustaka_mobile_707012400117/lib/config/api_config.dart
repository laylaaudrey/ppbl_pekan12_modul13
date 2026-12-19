import 'package:flutter/foundation.dart';

class ApiConfig {
  // Chrome: 127.0.0.1; Android emulator: 10.0.2.2.
  // HP fisik: --dart-define=API_BASE_URL=http://IP_LAPTOP:8000/api
  static const int port = 8000;
  static const String prefix = 'api';
  static const String overrideUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl {
    if (overrideUrl.isNotEmpty) {
      return overrideUrl.replaceFirst(RegExp(r'/+$'), '');
    }
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2' : '127.0.0.1';
    return 'http://$host:$port/$prefix';
  }
}
