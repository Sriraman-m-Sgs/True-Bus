import 'dart:async';

/// Coordinates protected API session-expiry detection and single-shot
/// recovery without introducing circular imports between API services and UI.
class AuthSessionCoordinator {
  AuthSessionCoordinator._();

  static Future<void> Function(String message)? _onSessionExpired;
  static Future<void>? _activeExpiryHandling;

  /// Registers the global app-level handler invoked when a protected API
  /// rejects the active session (e.g. HTTP 401/403 or
  /// `"Session logged out. Please login again."`).
  static void registerSessionExpiredHandler(
    Future<void> Function(String message)? handler,
  ) {
    _onSessionExpired = handler;
  }

  /// Returns `true` when [message] represents a session/token authentication
  /// failure (never treating ordinary validation or business errors as expiry).
  static bool isUnauthorizedErrorMessage(String message) {
    final normalized = message.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return normalized.contains('session logged out') ||
        normalized.contains('please login again') ||
        normalized.contains('please log in again') ||
        normalized.contains('session expired') ||
        normalized.contains('expired') ||
        normalized.contains('unauthorized') ||
        normalized.contains('invalid token') ||
        normalized.contains('token invalid');
  }

  /// Triggers the registered global expiry handler once across concurrent
  /// unauthorized protected API failures.
  static Future<void> notifySessionExpired(String message) {
    final handler = _onSessionExpired;
    if (handler == null) return Future<void>.value();
    if (_activeExpiryHandling != null) {
      return _activeExpiryHandling!;
    }
    final future = handler(message);
    _activeExpiryHandling = future;
    return future.whenComplete(() {
      if (identical(_activeExpiryHandling, future)) {
        _activeExpiryHandling = null;
      }
    });
  }
}

