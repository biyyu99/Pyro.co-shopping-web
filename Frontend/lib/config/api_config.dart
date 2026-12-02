import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  /// Mengembalikan Base URL yang sesuai secara otomatis:
  /// - Web / Windows: http://localhost:5000/api
  /// - Android Emulator: http://10.0.2.2:5000/api
  /// Menggunakan package:flutter/foundation.dart (100% aman untuk Web, tidak memakai dart:io)
  static String get baseUrl {
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) {
      return envUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:5000/api';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api';
    }

    return 'http://localhost:5000/api';
  }
}
