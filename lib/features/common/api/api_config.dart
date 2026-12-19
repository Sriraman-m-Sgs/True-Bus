import 'package:flutter/foundation.dart';

/// Centralized public API and application configuration for TRUE BUS services.
/// Holds only non-sensitive public app metadata (never user tokens or user IDs).
class ApiConfig {
  ApiConfig._();

  static const String _baseUrl = 'https://true-bus.in/ai/api/m_api/';

  /// Centralized application/company identifier used for pre-auth Login (`type: 2500`)
  /// and unauthenticated public lookups.
  static const String cid = '77773333';

  /// Public app signature sent during initial SMS OTP login (`type: 2500`).
  static const String appSignature = 'itufuifyfufu';

  /// Temporary development flag: prints the user-entered OTP in Verify OTP (`type: 2501`)
  /// request logs when [kDebugMode] is true. Set to `false` to mask OTP values cleanly.
  static bool enableOtpDebugLogging = true;

  static Uri get baseUri => Uri.parse(_baseUrl);
}

