import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class AppConfig {
  static const String env = String.fromEnvironment(
    'ENV',
    defaultValue: 'test',
  );

  static bool get isProd => env == 'prod';

  static const String _definedApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get apiBaseUrl {
    if (_definedApiBaseUrl.isNotEmpty) {
      return _definedApiBaseUrl.endsWith('/')
          ? _definedApiBaseUrl.substring(0, _definedApiBaseUrl.length - 1)
          : _definedApiBaseUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:8080/api';
    }

    // Android emulator reaches host machine localhost via 10.0.2.2
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080/api';
    }

    return 'http://localhost:8080/api';
  }

  const AppConfig._();
}
