/// Centralized public API and application configuration for TRUE BUS services.
/// Holds only non-sensitive public app metadata (never user tokens or user IDs).
class ApiConfig {
  ApiConfig._();

  static const String _baseUrl = 'https://true-bus.in/ai/api/m_api/';

  /// Base URL used when resolving relative backend media paths (for example
  /// `images/card1.png`) alongside full `https://true-bus.in/ai/api/truebus_image/...` URLs.
  static const String mediaBaseUrl = 'https://true-bus.in/ai/api/';

  /// Centralized application/company identifier used for pre-auth Login (`type: 2500`)
  /// and unauthenticated public lookups.
  static const String cid = '77773333';

  /// Public app signature sent during initial SMS OTP login (`type: 2500`).
  static const String appSignature = 'itufuifyfufu';

  /// Development flag: prints the user-entered OTP in Verify OTP (`type: 2501`)
  /// request logs when enabled in debug builds. Keep `false` by default.
  static bool enableOtpDebugLogging = false;

  static Uri get baseUri => Uri.parse(_baseUrl);

  static Uri get mediaBaseUri => Uri.parse(mediaBaseUrl);

  /// Resolves backend-returned media paths cleanly:
  /// - Full `http://` or `https://` URLs are returned trimmed as-is.
  /// - Relative backend paths (e.g. `images/card1.png`) resolve against [mediaBaseUri].
  /// - Bundled `Assets/` and local OS file paths are preserved unchanged.
  static String resolveMediaUrl(String? rawPath) {
    final trimmed = rawPath?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }
    if (lower.startsWith('assets/') ||
        trimmed.startsWith('/') ||
        RegExp(r'^[A-Za-z]:[/\\]').hasMatch(trimmed)) {
      return trimmed;
    }
    return mediaBaseUri.resolve(trimmed).toString();
  }
}

