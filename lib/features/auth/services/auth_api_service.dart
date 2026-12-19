import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/models/category_save_response_model.dart';
import 'package:true_travels/features/auth/models/login_response_model.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';

class AuthApiException implements Exception {
  final String message;

  const AuthApiException(this.message);

  @override
  String toString() => message;
}

class UnauthorizedApiException extends AuthApiException {
  const UnauthorizedApiException([
    super.message = 'Session expired. Please log in again.',
  ]);
}

/// Service responsible for TRUE BUS authentication HTTP API calls.
class AuthApiService {
  AuthApiService._();

  static const String sTypeSmsOnly = '1';
  static const String defaultLt = '11';
  static const String defaultLn = '11';
  static const String loginType = '2500';
  static const String verifyOtpType = '2501';
  static const String categoryListType = '2503';
  static const String categoryListAction = 'list';
  static const String categorySaveAction = 'save';
  static const String categoryDefaultLt = '32';
  static const String categoryDefaultLn = '23';

  static Future<LoginResponseModel> loginWithMobile({
    required String mobile,
    String referralCode = '',
    String? cid,
  }) async {
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();
    final resolvedCid = (cid != null && cid.trim().isNotEmpty)
        ? cid.trim()
        : ApiConfig.cid;
    final String resolvedLt = defaultLt;
    final String resolvedLn = defaultLn;

    final Map<String, String> body = {
      'cid': resolvedCid,
      'mobile': mobile,
      's_type': sTypeSmsOnly,
      'device_id': resolvedDeviceId,
      'lt': resolvedLt,
      'ln': resolvedLn,
      'type': loginType,
      'referral_code': referralCode.trim(),
      'app_signature': ApiConfig.appSignature,
    };

    final decoded = await _postForm(
      body,
      apiName: 'Login API (type: $loginType)',
      httpErrorMessagePrefix: 'Unable to complete login request',
      fallbackErrorMessage:
          'Something went wrong while logging in. Please try again.',
    );

    return LoginResponseModel.fromJson(decoded);
  }

  static Future<VerifyOtpResponseModel> verifyLoginOtp({
    required String cid,
    required String mobile,
    required String enteredOtp,
    required String fToken,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedCid = cid.trim();
    final resolvedMobile = mobile.trim();
    final resolvedOtp = enteredOtp.trim();
    final resolvedToken = fToken.trim();

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Session credentials are missing. Please log in again.',
      );
    }
    if (resolvedMobile.isEmpty || resolvedOtp.isEmpty) {
      throw const AuthApiException(
        'Mobile number and OTP are required to verify login.',
      );
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'mobile': resolvedMobile,
      'otp': resolvedOtp,
      'token': resolvedToken,
      'device_id': resolvedDeviceId,
      'ln': ln,
      'lt': lt,
      'type': verifyOtpType,
    };

    final decoded = await _postForm(
      body,
      apiName: 'Verify OTP API (type: $verifyOtpType)',
      httpErrorMessagePrefix: 'Unable to verify OTP request',
      fallbackErrorMessage:
          'Something went wrong while verifying OTP. Please try again.',
    );

    return VerifyOtpResponseModel.fromJson(decoded);
  }

  /// Fetches the role/category list (`type: 2503`, `action: list`) for role selection.
  /// Retrieves the verified session CID from [AuthStorageService] when omitted,
  /// falling back to public [ApiConfig.cid] only if no authenticated session exists.
  static Future<CategoryListResponseModel> fetchCategoryList({
    String? cid,
    String lt = categoryDefaultLt,
    String ln = categoryDefaultLn,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? ApiConfig.cid);
    if (resolvedCid.isEmpty) {
      throw const AuthApiException(
        'Application identifier is missing. Please try again.',
      );
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'action': categoryListAction,
      'type': categoryListType,
      'ln': ln,
      'lt': lt,
      'device_id': resolvedDeviceId,
    };

    final decoded = await _postForm(
      body,
      apiName: 'Category List API (type: $categoryListType, action: $categoryListAction)',
      httpErrorMessagePrefix: 'Unable to load category list',
      fallbackErrorMessage:
          'Something went wrong while loading categories. Please try again.',
    );

    return CategoryListResponseModel.fromJson(decoded);
  }

  /// Saves the selected role/category (`type: 2503`, `action: save`).
  /// Reads missing credentials from [AuthStorageService] when omitted, and rejects
  /// requests safely if verified `cid`, `token`, or `mobile` are unavailable.
  static Future<CategorySaveResponseModel> saveCategory({
    String? cid,
    String? mobile,
    String? token,
    required String categoryId,
    String lt = categoryDefaultLt,
    String ln = categoryDefaultLn,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? '');
    final resolvedMobile = mobile != null
        ? mobile.trim()
        : ((await AuthStorageService.getMobile()) ?? '');
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');
    final resolvedCategoryId = categoryId.trim();

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session credentials are missing. Please log in again.',
      );
    }
    if (resolvedMobile.isEmpty || resolvedCategoryId.isEmpty) {
      throw const AuthApiException(
        'Mobile number and category selection are required.',
      );
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'action': categorySaveAction,
      'type': categoryListType,
      'ln': ln,
      'lt': lt,
      'device_id': resolvedDeviceId,
      'mobile': resolvedMobile,
      'token': resolvedToken,
      'cat': resolvedCategoryId,
    };

    final decoded = await _postForm(
      body,
      apiName: 'Category Save API (type: $categoryListType, action: $categorySaveAction)',
      httpErrorMessagePrefix: 'Unable to save selected category',
      fallbackErrorMessage:
          'Something went wrong while saving category. Please try again.',
    );

    return CategorySaveResponseModel.fromJson(decoded);
  }

  static Future<Map<String, dynamic>> _postForm(
    Map<String, String> body, {
    required String apiName,
    required String httpErrorMessagePrefix,
    required String fallbackErrorMessage,
  }) async {
    try {
      final response = await ApiWrapper.post(
        ApiConfig.baseUri,
        apiName: apiName,
        body: body,
      );

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw UnauthorizedApiException(
          'Session expired or unauthorized (HTTP ${response.statusCode}).',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthApiException(
          '$httpErrorMessagePrefix (HTTP ${response.statusCode}).',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        const error = AuthApiException(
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

      return decoded;
    } on AuthApiException {
      rethrow;
    } on TimeoutException {
      throw const AuthApiException(
        'Request timed out. Please check your connection and try again.',
      );
    } on SocketException {
      throw const AuthApiException(
        'No internet connection. Please check your network and try again.',
      );
    } on http.ClientException {
      throw const AuthApiException(
        'Network error while connecting to server. Please try again.',
      );
    } on FormatException catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw const AuthApiException(
        'Invalid response received from server. Please try again.',
      );
    } catch (e) {
      ApiLogger.logError(
        apiName: apiName,
        method: 'POST',
        url: ApiConfig.baseUri,
        error: e,
      );
      throw AuthApiException(fallbackErrorMessage);
    }
  }
}
