import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/models/wishlist_models.dart';

class WishlistApiException implements Exception {
  final String message;

  const WishlistApiException(this.message);

  @override
  String toString() => message;
}

/// Service integrating TRUE BUS Customer Wishlist backend APIs:
/// - `2526`: Wishlist Toggle
/// - `2527`: Wishlist Remove
/// - `2528`: Wishlist View
/// - `2529`: Wishlist IDs
class WishlistApiService {
  WishlistApiService._();

  static const String wishlistToggleType = '2526';
  static const String wishlistRemoveType = '2527';
  static const String wishlistViewType = '2528';
  static const String wishlistIdsType = '2529';

  static const String defaultLt = AuthApiService.defaultLt;
  static const String defaultLn = AuthApiService.defaultLn;

  /// Toggles wishlist state (`add` / `remove`) for [busId] using API `2526`.
  static Future<WishlistToggleResponseModel> toggleWishlist({
    required String busId,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    if (!_isValidBackendBusId(resolvedBusId)) {
      throw const WishlistApiException(
        'A valid backend vehicle ID is required to update wishlist.',
      );
    }

    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': wishlistToggleType,
      'token': credentials.token,
      'bus_id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Wishlist Toggle API (type: $wishlistToggleType)',
      httpErrorMessagePrefix: 'Unable to update wishlist',
      fallbackErrorMessage:
          'Unable to update your wishlist right now. Please try again.',
    );

    return WishlistToggleResponseModel.fromJson(decoded);
  }

  /// Explicitly removes [busId] from the Customer's wishlist using API `2527`.
  static Future<WishlistRemoveResponseModel> removeWishlistItem({
    required String busId,
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedBusId = busId.trim();
    if (!_isValidBackendBusId(resolvedBusId)) {
      throw const WishlistApiException(
        'A valid backend vehicle ID is required to remove from wishlist.',
      );
    }

    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': wishlistRemoveType,
      'token': credentials.token,
      'bus_id': resolvedBusId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Wishlist Remove API (type: $wishlistRemoveType)',
      httpErrorMessagePrefix: 'Unable to remove vehicle from wishlist',
      fallbackErrorMessage:
          'Unable to remove this vehicle from your wishlist right now.',
    );

    return WishlistRemoveResponseModel.fromJson(decoded);
  }

  /// Fetches the authenticated Customer's full wishlist using API `2528`.
  static Future<WishlistViewResponseModel> fetchWishlistView({
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': wishlistViewType,
      'token': credentials.token,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Wishlist View API (type: $wishlistViewType)',
      httpErrorMessagePrefix: 'Unable to load wishlist',
      fallbackErrorMessage:
          'Unable to load your wishlist right now. Please try again.',
    );

    return WishlistViewResponseModel.fromJson(decoded);
  }

  /// Fetches liked vehicle IDs for the authenticated Customer using API `2529`.
  static Future<WishlistIdsResponseModel> fetchWishlistIds({
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final credentials = await _requireCustomerCredentials(
      cid: cid,
      token: token,
    );
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': credentials.cid,
      'type': wishlistIdsType,
      'token': credentials.token,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postFormData(
      body,
      apiName: 'Wishlist IDs API (type: $wishlistIdsType)',
      httpErrorMessagePrefix: 'Unable to load wishlist IDs',
      fallbackErrorMessage:
          'Unable to synchronize wishlist state right now. Please try again.',
    );

    return WishlistIdsResponseModel.fromJson(decoded);
  }

  static bool isValidBackendBusId(String rawId) =>
      _isValidBackendBusId(rawId);

  static bool _isValidBackendBusId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower == '0' || lower == 'null' || lower == 'undefined') return false;
    if (lower.startsWith('veh_') ||
        lower.startsWith('demo_') ||
        lower.startsWith('phase') ||
        lower.startsWith('sample_')) {
      return false;
    }
    final numeric = int.tryParse(trimmed);
    if (numeric != null && numeric <= 0) return false;
    return true;
  }

  static Future<bool> _isOwnerSessionActive() async {
    try {
      final session = await AuthStorageService.readVerifiedSession();
      final cusType = (session['cus_type'] ?? '').trim();
      final cusTypeName = (session['cus_type_name'] ?? '').trim().toLowerCase();
      return cusType == '1' || cusTypeName == 'owner';
    } catch (_) {
      return false;
    }
  }

  static Future<({String cid, String token})> _requireCustomerCredentials({
    String? cid,
    String? token,
  }) async {
    if (token == null && await _isOwnerSessionActive()) {
      throw const WishlistApiException(
        'Wishlist is available for Customer accounts only.',
      );
    }

    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? ApiConfig.cid);
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session is missing or expired. Please login again.',
      );
    }

    return (cid: resolvedCid, token: resolvedToken);
  }

  static bool _isExplicitTokenExpiryMessage(String message) {
    final normalized = message.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    return normalized.contains('session logged out') ||
        normalized.contains('please login again') ||
        normalized.contains('please log in again') ||
        normalized.contains('session expired') ||
        normalized.contains('expired') ||
        normalized.contains('invalid token') ||
        normalized.contains('token invalid');
  }

  static Future<Map<String, dynamic>> _postFormData(
    Map<String, String> body, {
    Duration timeout = const Duration(seconds: 30),
    required String apiName,
    required String httpErrorMessagePrefix,
    required String fallbackErrorMessage,
  }) async {
    try {
      final response = await ApiWrapper.postFormData(
        ApiConfig.baseUri,
        apiName: apiName,
        body: body,
        timeout: timeout,
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        if (response.statusCode == 403 && await _isOwnerSessionActive()) {
          throw const WishlistApiException(
            'Wishlist is available for Customer accounts only.',
          );
        }
        final msg =
            'Session expired or unauthorized (HTTP ${response.statusCode}).';
        await AuthSessionCoordinator.notifySessionExpired(msg);
        throw UnauthorizedApiException(msg);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw WishlistApiException(
          '$httpErrorMessagePrefix (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        const error = WishlistApiException(
          'Unexpected response format from server. Please try again.',
        );
        ApiLogger.logError(
          apiName: apiName,
          method: 'POST',
          url: ApiConfig.baseUri,
          error: error,
        );
        throw error;
      }

      final bool hasBodyToken = (body['token'] ?? '').trim().isNotEmpty;
      if (hasBodyToken &&
          (decoded['error'] == true || decoded['error'] == 'true')) {
        final rawErrorMsg = decoded['error_msg']?.toString().trim() ?? '';
        if (_isExplicitTokenExpiryMessage(rawErrorMsg) ||
            (!await _isOwnerSessionActive() &&
                AuthSessionCoordinator.isUnauthorizedErrorMessage(
                  rawErrorMsg,
                ))) {
          final msg = rawErrorMsg.isNotEmpty
              ? rawErrorMsg
              : 'Session logged out. Please login again.';
          await AuthSessionCoordinator.notifySessionExpired(msg);
          throw UnauthorizedApiException(msg);
        }
      }

      return decoded;
    } on UnauthorizedApiException {
      rethrow;
    } on WishlistApiException {
      rethrow;
    } on TimeoutException {
      throw const WishlistApiException(
        'Request timed out. Please check your internet connection and try again.',
      );
    } on SocketException {
      throw const WishlistApiException(
        'No internet connection. Please check your network and try again.',
      );
    } on http.ClientException {
      throw const WishlistApiException(
        'Network error while connecting to server. Please try again.',
      );
    } on FormatException catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw const WishlistApiException(
        'Invalid response received from server. Please try again.',
      );
    } catch (_) {
      throw WishlistApiException(fallbackErrorMessage);
    }
  }
}

