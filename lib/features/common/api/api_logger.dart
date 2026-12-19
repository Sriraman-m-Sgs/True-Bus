import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:true_travels/features/common/api/api_config.dart';

/// Centralized debug-only API logger for TRUE BUS HTTP services.
/// Automatically disabled in release builds via [kDebugMode] and masks
/// authentication credentials, OTPs, PII, and document/file payloads.
class ApiLogger {
  ApiLogger._();

  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  static bool? _debugIsDebugModeOverride;

  @visibleForTesting
  static set isDebugModeOverride(bool? value) =>
      _debugIsDebugModeOverride = value;

  static bool get _isDebugLoggingEnabled =>
      kDebugMode && (_debugIsDebugModeOverride ?? true);

  static const Set<String> _redactedKeys = {
    'token',
    'f_token',
    'ftoken',
    'access_token',
    'refresh_token',
    'auth_token',
    'id_token',
    'session_token',
    'x-api-key',
    'api_key',
    'apikey',
    'authorization',
    'cookie',
    'set-cookie',
    'otp',
    'password',
    'passwd',
    'pwd',
    'pin',
    'secret',
    'client_secret',
    'private_key',
    'message',
  };

  static const Set<String> _redactedSubstrings = {
    'token',
    'password',
    'passwd',
    'secret',
    'otp',
    'document',
    'file_data',
    'base64',
    'aadhar',
    'aadhaar',
    'pan_card',
    'license_doc',
    'rc_doc',
  };

  static const Set<String> _phoneKeys = {
    'mobile',
    'phone',
    'phone_number',
    'whatsapp',
    'recipients',
  };

  static const Set<String> _emailKeys = {
    'email',
    'email_id',
  };

  /// Derives a readable API label from request parameters or URL when no explicit name is given.
  static String resolveApiName(Uri url, {Map<String, dynamic>? body, String? apiName}) {
    if (apiName != null && apiName.trim().isNotEmpty) {
      return apiName.trim();
    }
    final type = body?['type']?.toString().trim() ?? '';
    final action = body?['action']?.toString().trim() ?? '';
    if (type.isNotEmpty && action.isNotEmpty) {
      return 'API (type: $type, action: $action)';
    }
    if (type.isNotEmpty) {
      return 'API (type: $type)';
    }
    return url.path.isNotEmpty ? url.path : url.toString();
  }

  /// Logs an outgoing HTTP request in debug mode only.
  static void logRequest({
    required String apiName,
    required String method,
    required Uri url,
    Map<String, String>? headers,
    Object? body,
  }) {
    if (!_isDebugLoggingEnabled) return;

    final buffer = StringBuffer()
      ..writeln('============================================================')
      ..writeln('[API REQUEST] $apiName')
      ..writeln('Endpoint : $url')
      ..writeln('Method   : ${method.toUpperCase()}');

    if (headers != null && headers.isNotEmpty) {
      buffer.writeln('Headers  : ${_formatPretty(sanitize(headers))}');
    }
    if (body != null) {
      final decodedBody = _decodeIfJson(body);
      final bool isVerifyOtpRequest =
          decodedBody is Map &&
          decodedBody['type']?.toString().trim() == '2501';
      final bool shouldLogEnteredOtp =
          _isDebugLoggingEnabled &&
          ApiConfig.enableOtpDebugLogging &&
          isVerifyOtpRequest;
      if (shouldLogEnteredOtp) {
        final enteredOtp = decodedBody['otp']?.toString().trim() ?? '';
        buffer.writeln('Entered OTP : $enteredOtp');
      }
      buffer.writeln(
        'Params   : ${_formatPretty(sanitize(decodedBody, allowOtp: shouldLogEnteredOtp))}',
      );
    }
    buffer.write('============================================================');

    _printChunked(buffer.toString());
  }

  /// Logs an HTTP response with status code, success/failure indicator, and pretty JSON body.
  static void logResponse({
    required String apiName,
    required String method,
    required Uri url,
    required int statusCode,
    required String body,
    Object? requestBody,
    int? durationMs,
  }) {
    if (!_isDebugLoggingEnabled) return;

    final dynamic decoded = _tryDecodeJson(body);
    final dynamic decodedRequest =
        requestBody != null ? _decodeIfJson(requestBody) : null;
    final bool isLoginApiResponse =
        (decodedRequest is Map &&
            decodedRequest['type']?.toString().trim() == '2500') ||
        apiName.contains('type: 2500');
    final bool shouldShowLoginOtp =
        _isDebugLoggingEnabled &&
        ApiConfig.enableOtpDebugLogging &&
        isLoginApiResponse;

    final bool isHttpSuccess = statusCode >= 200 && statusCode < 300;
    final bool hasApiErrorFlag =
        decoded is Map && (decoded['error'] == true || decoded['error'] == 'true');
    final String outcome = (!isHttpSuccess || hasApiErrorFlag)
        ? (hasApiErrorFlag ? 'FAILED (error: true)' : 'FAILED')
        : 'SUCCESS';

    final String formattedBody = decoded != null
        ? _formatPretty(sanitize(decoded, allowOtp: shouldShowLoginOtp))
        : (body.trim().isEmpty ? '<empty>' : body);

    final buffer = StringBuffer()
      ..writeln('------------------------------------------------------------')
      ..writeln('[API RESPONSE] $apiName')
      ..writeln('Endpoint : $url')
      ..writeln('Method   : ${method.toUpperCase()}')
      ..writeln('Status   : $statusCode ($outcome)');

    if (durationMs != null) {
      buffer.writeln('Duration : ${durationMs}ms');
    }

    if (shouldShowLoginOtp && decoded is Map) {
      final responseOtp = decoded['otp']?.toString().trim() ?? '';
      if (responseOtp.isNotEmpty) {
        buffer.writeln('Backend OTP : $responseOtp');
      }
    }

    buffer
      ..writeln('Body     :')
      ..writeln(formattedBody)
      ..write('------------------------------------------------------------');

    _printChunked(buffer.toString());
  }

  /// Logs API transport or parsing exceptions with API name and endpoint context.
  static void logError({
    required String apiName,
    required String method,
    required Uri url,
    required Object error,
    int? durationMs,
  }) {
    if (!_isDebugLoggingEnabled) return;

    final buffer = StringBuffer()
      ..writeln('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!')
      ..writeln('[API ERROR] $apiName')
      ..writeln('Endpoint : $url')
      ..writeln('Method   : ${method.toUpperCase()}');

    if (durationMs != null) {
      buffer.writeln('Duration : ${durationMs}ms');
    }

    buffer
      ..writeln('Error    : $error')
      ..write('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!');

    _printChunked(buffer.toString());
  }

  /// Recursively masks sensitive keys across maps and lists prior to logging.
  /// When [allowOtp] is true, only top-level `otp` is preserved when debug logging
  /// and [ApiConfig.enableOtpDebugLogging] are both enabled.
  @visibleForTesting
  static dynamic sanitize(dynamic value, {bool allowOtp = false}) {
    if (value is Map) {
      final result = <String, dynamic>{};
      value.forEach((rawKey, rawVal) {
        final key = rawKey.toString();
        result[key] = _sanitizeEntry(key, rawVal, allowOtp: allowOtp);
      });
      return result;
    }
    if (value is List) {
      return value.map((item) => sanitize(item, allowOtp: false)).toList();
    }
    return value;
  }

  static dynamic _sanitizeEntry(
    String key,
    dynamic rawVal, {
    bool allowOtp = false,
  }) {
    final normalized = key.trim().toLowerCase();

    if (allowOtp &&
        normalized == 'otp' &&
        _isDebugLoggingEnabled &&
        ApiConfig.enableOtpDebugLogging) {
      return rawVal;
    }

    if (_redactedKeys.contains(normalized) ||
        _redactedSubstrings.any(normalized.contains)) {
      return '***';
    }
    if (_phoneKeys.contains(normalized)) {
      if (rawVal is List) {
        return rawVal.map((item) => maskPhone(item.toString())).toList();
      }
      return maskPhone(rawVal?.toString() ?? '');
    }
    if (_emailKeys.contains(normalized)) {
      return maskEmail(rawVal?.toString() ?? '');
    }
    return sanitize(rawVal, allowOtp: false);
  }

  @visibleForTesting
  static String maskPhone(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= 4) return '****';
    return '${'*' * (trimmed.length - 4)}${trimmed.substring(trimmed.length - 4)}';
  }

  @visibleForTesting
  static String maskEmail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 1) return '***';
    return '${trimmed[0]}***${trimmed.substring(atIndex)}';
  }

  static dynamic _decodeIfJson(Object body) {
    if (body is String) {
      return _tryDecodeJson(body) ?? body;
    }
    return body;
  }

  static dynamic _tryDecodeJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (!trimmed.startsWith('{') && !trimmed.startsWith('[')) return null;
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
  }

  static String _formatPretty(dynamic data) {
    if (data is Map || data is List) {
      try {
        return _prettyEncoder.convert(data);
      } catch (_) {
        return data.toString();
      }
    }
    return data.toString();
  }

  static void _printChunked(String message) {
    for (final line in message.split('\n')) {
      if (line.length <= 800) {
        debugPrint(line);
      } else {
        for (int start = 0; start < line.length; start += 800) {
          final end = (start + 800 < line.length) ? start + 800 : line.length;
          debugPrint(line.substring(start, end));
        }
      }
    }
  }
}

