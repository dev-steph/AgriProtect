import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

/// Base URL for the AgriProtect NestJS API (`/api/v1`).
///
/// Override at run time:
/// ```bash
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
/// ```
class ApiConfig {
  static const String _envBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Resolved API root, e.g. `http://localhost:3000/api/v1`.
  static String get baseUrl {
    if (_envBase.isNotEmpty) return _envBase;

    if (kIsWeb) {
      return 'http://localhost:3000/api/v1';
    }

    // Android emulator cannot reach host via localhost — use 10.0.2.2
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:3000/api/v1';
      }
    } catch (_) {
      // Platform not available
    }

    // iOS simulator, Windows desktop, etc.
    return 'http://localhost:3000/api/v1';
  }

  static const Duration connectTimeout = Duration(seconds: 12);
}
