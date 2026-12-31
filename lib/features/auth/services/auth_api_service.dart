import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/models/category_save_response_model.dart';
import 'package:true_travels/features/auth/models/login_response_model.dart';
import 'package:true_travels/features/auth/models/logout_response_model.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/profile/models/pincode_lookup_response_model.dart';
import 'package:true_travels/features/profile/models/profile_save_response_model.dart';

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
  static const String logoutType = '2502';
  static const String categoryListType = '2503';
  static const String categoryListAction = 'list';
  static const String categorySaveAction = 'save';
  static const String categoryDefaultLt = '32';
  static const String categoryDefaultLn = '23';
  static const String pincodeLookupType = '2507';
  static const String profileSaveType = '2510';
  static const String profileViewType = '2511';
  static const int maxProfileImageBytes = 2 * 1024 * 1024;
  static const Set<String> allowedProfileImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  /// Validates an optional profile image path against size (<= 2 MB) and
  /// format (JPG/PNG/WEBP) constraints. Returns `null` if valid.
  static Future<String?> validateProfileImageFile(String filePath) async {
    final trimmed = filePath.trim();
    if (trimmed.isEmpty) {
      return 'Selected image path is invalid.';
    }
    final dotIndex = trimmed.lastIndexOf('.');
    final ext = (dotIndex != -1 && dotIndex < trimmed.length - 1)
        ? trimmed.substring(dotIndex + 1).toLowerCase()
        : '';
    if (!allowedProfileImageExtensions.contains(ext)) {
      return 'Profile image must be a JPG, PNG, or WEBP file.';
    }
    final file = File(trimmed);
    if (!await file.exists()) {
      return 'Selected image file could not be found.';
    }
    final length = await file.length();
    if (length <= 0) {
      return 'Selected image file is empty.';
    }
    if (length > maxProfileImageBytes) {
      return 'Profile image must be 2 MB or smaller.';
    }
    return null;
  }

  /// Initiates mobile-number OTP login (`type: 2500`).
  ///
  /// Note: Referral code submission is omitted from the request body because
  /// referral submission is pending backend API support in the verified contract.
  static Future<LoginResponseModel> loginWithMobile({
    required String mobile,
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
      'app_signature': ApiConfig.appSignature,
    };

    final decoded = await _postForm(
      body,
      useMultipartFormData: true,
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
      useMultipartFormData: true,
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
      useMultipartFormData: true,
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
      useMultipartFormData: true,
      isProtected: true,
      apiName: 'Category Save API (type: $categoryListType, action: $categorySaveAction)',
      httpErrorMessagePrefix: 'Unable to save selected category',
      fallbackErrorMessage:
          'Something went wrong while saving category. Please try again.',
    );

    return CategorySaveResponseModel.fromJson(decoded);
  }

  static String? _normalizePositiveId(String? raw) {
    final trimmed = raw?.trim() ?? '';
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty ||
        trimmed == '0' ||
        lower == 'null' ||
        lower == 'undefined') {
      return null;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed != null && parsed <= 0) {
      return null;
    }
    return trimmed;
  }

  /// Logs out the currently authenticated Owner or Customer user (`type: 2502`).
  /// Reads `f_token`, `cid`, and optional `led_id` from [AuthStorageService]
  /// when omitted, never hardcoding credentials or substituting response IDs.
  static Future<LogoutResponseModel> logout({
    String? cid,
    String? token,
    String? ledId,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');
    if (resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session credentials are missing. Please log in again.',
      );
    }

    final storedCid = await AuthStorageService.getCid();
    final resolvedCid = (cid != null && cid.trim().isNotEmpty)
        ? cid.trim()
        : ((storedCid != null && storedCid.trim().isNotEmpty)
            ? storedCid.trim()
            : ApiConfig.cid);
    if (resolvedCid.isEmpty) {
      throw const AuthApiException(
        'Application identifier is missing. Please try again.',
      );
    }

    final resolvedLedId = _normalizePositiveId(ledId) ??
        _normalizePositiveId(await AuthStorageService.getLedId()) ??
        _normalizePositiveId(await AuthStorageService.getUserId());
    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': logoutType,
      'token': resolvedToken,
      'led_id': ?resolvedLedId,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postForm(
      body,
      useMultipartFormData: true,
      isProtected: false,
      apiName: 'Logout API (type: $logoutType)',
      httpErrorMessagePrefix: 'Unable to log out right now',
      fallbackErrorMessage:
          'Something went wrong while logging out. Please try again.',
    );

    return LogoutResponseModel.fromJson(decoded);
  }

  /// Looks up city, district, state, and locality areas for a 6-digit Indian [pincode] (`type: 2507`).
  static Future<PincodeLookupResponseModel> lookupPincode({
    String? cid,
    required String pincode,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedPincode = pincode.trim();
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(resolvedPincode)) {
      throw const AuthApiException('Please enter a valid 6-digit Indian pincode.');
    }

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
      'type': pincodeLookupType,
      'pincode': resolvedPincode,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postForm(
      body,
      useMultipartFormData: true,
      apiName: 'Pincode Lookup API (type: $pincodeLookupType)',
      httpErrorMessagePrefix: 'Unable to look up pincode details',
      fallbackErrorMessage:
          'Something went wrong while looking up pincode details. Please try again.',
    );

    return PincodeLookupResponseModel.fromJson(decoded);
  }

  /// Inserts or updates the authenticated user's profile (`type: 2510`).
  /// Uses session credentials when omitted and omits empty optional fields.
  static Future<ProfileSaveResponseModel> saveProfile({
    String? cid,
    String? token,
    required String name,
    required String pincode,
    String email = '',
    String city = '',
    String state = '',
    String location = '',
    String address = '',
    String? imagePath,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? '');
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session credentials are missing. Please log in again.',
      );
    }

    final resolvedName = name.trim();
    final resolvedPincode = pincode.trim();
    if (resolvedName.isEmpty) {
      throw const AuthApiException('Full name is required.');
    }
    if (resolvedName.length > 50) {
      throw const AuthApiException('Full name cannot exceed 50 characters.');
    }
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(resolvedPincode)) {
      throw const AuthApiException('Please enter a valid 6-digit Indian pincode.');
    }

    final List<http.MultipartFile> files = <http.MultipartFile>[];
    final trimmedImagePath = imagePath?.trim() ?? '';
    if (trimmedImagePath.isNotEmpty) {
      final imageError = await validateProfileImageFile(trimmedImagePath);
      if (imageError != null) {
        throw AuthApiException(imageError);
      }
      files.add(await http.MultipartFile.fromPath('image', trimmedImagePath));
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': profileSaveType,
      'token': resolvedToken,
      'name': resolvedName,
      'pincode': resolvedPincode,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final trimmedEmail = email.trim();
    final trimmedCity = city.trim();
    final trimmedState = state.trim();
    final trimmedLocation = location.trim();
    final trimmedAddress = address.trim();

    if (trimmedEmail.isNotEmpty) body['email'] = trimmedEmail;
    if (trimmedCity.isNotEmpty) body['city'] = trimmedCity;
    if (trimmedState.isNotEmpty) body['state'] = trimmedState;
    if (trimmedLocation.isNotEmpty) body['location'] = trimmedLocation;
    if (trimmedAddress.isNotEmpty) body['address'] = trimmedAddress;

    final decoded = await _postForm(
      body,
      useMultipartFormData: true,
      isProtected: true,
      files: files,
      apiName: 'Profile Insert/Update API (type: $profileSaveType)',
      httpErrorMessagePrefix: 'Unable to save profile details',
      fallbackErrorMessage:
          'Something went wrong while saving profile details. Please try again.',
    );

    return ProfileSaveResponseModel.fromJson(decoded);
  }

  /// Fetches the authenticated user's saved profile (`type: 2511`).
  /// Reads active `cid` and verified `f_token` from [AuthStorageService] when omitted,
  /// and throws [UnauthorizedApiException] if session credentials are missing.
  static Future<ProfileSaveResponseModel> fetchProfile({
    String? cid,
    String? token,
    String lt = defaultLt,
    String ln = defaultLn,
  }) async {
    final resolvedCid = cid != null
        ? cid.trim()
        : ((await AuthStorageService.getCid()) ?? '');
    final resolvedToken = token != null
        ? token.trim()
        : ((await AuthStorageService.getToken()) ?? '');

    if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
      throw const UnauthorizedApiException(
        'Authentication session credentials are missing. Please log in again.',
      );
    }

    final resolvedDeviceId = await DeviceInfoService.getDeviceId();

    final Map<String, String> body = {
      'cid': resolvedCid,
      'type': profileViewType,
      'token': resolvedToken,
      'device_id': resolvedDeviceId,
      'lt': lt,
      'ln': ln,
    };

    final decoded = await _postForm(
      body,
      useMultipartFormData: true,
      isProtected: true,
      apiName: 'Profile View API (type: $profileViewType)',
      httpErrorMessagePrefix: 'Unable to load profile details',
      fallbackErrorMessage:
          'Something went wrong while loading profile details. Please try again.',
    );

    return ProfileSaveResponseModel.fromJson(decoded);
  }

  static Future<Map<String, dynamic>> _postForm(
    Map<String, String> body, {
    bool useMultipartFormData = false,
    bool isProtected = false,
    List<http.MultipartFile> files = const [],
    required String apiName,
    required String httpErrorMessagePrefix,
    required String fallbackErrorMessage,
  }) async {
    try {
      final response = useMultipartFormData
          ? await ApiWrapper.postFormData(
              ApiConfig.baseUri,
              apiName: apiName,
              body: body,
              files: files,
            )
          : await ApiWrapper.post(
              ApiConfig.baseUri,
              apiName: apiName,
              body: body,
            );

      if (response.statusCode == 401 || response.statusCode == 403) {
        final msg =
            'Session expired or unauthorized (HTTP ${response.statusCode}).';
        if (isProtected) {
          await AuthSessionCoordinator.notifySessionExpired(msg);
        }
        throw UnauthorizedApiException(msg);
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

      if (isProtected &&
          (decoded['error'] == true || decoded['error'] == 'true')) {
        final rawErrorMsg = decoded['error_msg']?.toString().trim() ?? '';
        if (AuthSessionCoordinator.isUnauthorizedErrorMessage(rawErrorMsg)) {
          final msg = rawErrorMsg.isNotEmpty
              ? rawErrorMsg
              : 'Session logged out. Please login again.';
          await AuthSessionCoordinator.notifySessionExpired(msg);
          throw UnauthorizedApiException(msg);
        }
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
