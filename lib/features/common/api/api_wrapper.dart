import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:true_travels/features/common/api/api_logger.dart';

/// Shared HTTP POST wrapper following the form-urlencoded API convention.
class ApiWrapper {
  ApiWrapper._();

  static http.Client _client = http.Client();

  @visibleForTesting
  static set client(http.Client client) => _client = client;

  @visibleForTesting
  static void resetClient() => _client = http.Client();

  static Future<http.Response> post(
    Uri url, {
    String? apiName,
    Map<String, String>? headers,
    required Map<String, String> body,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final requestHeaders = <String, String>{
      'Content-Type': 'application/x-www-form-urlencoded',
    };
    if (headers != null) {
      requestHeaders.addAll(headers);
    }

    final resolvedApiName = ApiLogger.resolveApiName(
      url,
      body: body,
      apiName: apiName,
    );
    final stopwatch = Stopwatch()..start();

    ApiLogger.logRequest(
      apiName: resolvedApiName,
      method: 'POST',
      url: url,
      headers: requestHeaders,
      body: body,
    );

    try {
      final response = await _client
          .post(
            url,
            headers: requestHeaders,
            body: body,
          )
          .timeout(timeout);
      stopwatch.stop();

      ApiLogger.logResponse(
        apiName: resolvedApiName,
        method: 'POST',
        url: url,
        statusCode: response.statusCode,
        body: response.body,
        requestBody: body,
        durationMs: stopwatch.elapsedMilliseconds,
      );

      return response;
    } catch (error) {
      stopwatch.stop();
      ApiLogger.logError(
        apiName: resolvedApiName,
        method: 'POST',
        url: url,
        error: error,
        durationMs: stopwatch.elapsedMilliseconds,
      );
      rethrow;
    }
  }
}

