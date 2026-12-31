import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';

/// Persists authenticated session fields securely without storing OTPs or passwords.
class AuthStorageService {
  AuthStorageService._();

  static const String _keyUserId = 'auth_user_id';
  static const String _keyLedId = 'auth_led_id';
  static const String _keyCid = 'auth_cid';
  static const String _keyMobile = 'auth_mobile';
  static const String _keyFToken = 'auth_f_token';
  static const String _keyIsNewUser = 'auth_is_new_user';
  static const String _keyCusType = 'auth_cus_type';
  static const String _keyCusTypeName = 'auth_cus_type_name';
  static const String _keyUserName = 'auth_user_name';
  static const String _keyUserLocation = 'auth_user_location';
  static const String _keyUserEmail = 'auth_user_email';
  static const String _keyProfileImage = 'auth_profile_image';
  static const String _keyReferralCode = 'auth_referral_code';
  static const String _keyExpiryDate = 'auth_expiry_date';
  static const String _accountCategoryMobilePrefix =
      'auth_account_category_mobile_';
  static const String _accountCategoryUserIdPrefix =
      'auth_account_category_uid_';

  static const FlutterSecureStorage _defaultStorage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      migrateWithBackup: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  static FlutterSecureStorage _storage = _defaultStorage;
  static int _sessionVersion = 0;
  static bool _hasCustomStorage = false;
  static bool _hasSavedSessionHint = false;
  static Map<String, String?>? _cachedVerifiedSession;

  /// Monotonic counter incremented whenever secure session state or backing
  /// storage changes so listeners can detect stale unauthenticated snapshots.
  static int get sessionVersion => _sessionVersion;

  static bool get hasCustomStorage => _hasCustomStorage;
  static bool get hasSavedSessionHint => _hasSavedSessionHint;
  static Map<String, String?>? get cachedVerifiedSession =>
      _cachedVerifiedSession == null
          ? null
          : Map<String, String?>.unmodifiable(_cachedVerifiedSession!);

  @visibleForTesting
  static void setStorage(FlutterSecureStorage storage) {
    _storage = storage;
    _hasCustomStorage = true;
    _cachedVerifiedSession = null;
    _sessionVersion++;
  }

  @visibleForTesting
  static void resetStorage() {
    _storage = _defaultStorage;
    _hasCustomStorage = false;
    _hasSavedSessionHint = false;
    _cachedVerifiedSession = null;
    _sessionVersion++;
  }

  static String _firstNonEmpty(String? primary, [String? secondary]) {
    final p = primary?.trim() ?? '';
    if (p.isNotEmpty) return p;
    final s = secondary?.trim() ?? '';
    return s;
  }

  static Future<String?> _safeRead(String key) async {
    try {
      return await _storage.read(key: key);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Persists session details only after Verify OTP succeeds.
  /// Falls back to already-resolved values from [AuthProvider] when OTP response
  /// omits fields, and never overwrites existing valid keys with empty strings.
  static Future<void> saveVerifiedSession(
    VerifyOtpResponseModel response, {
    required bool isNewUser,
    String? fallbackUserId,
    String? fallbackCid,
    String? fallbackMobile,
    String? fallbackFToken,
    String? fallbackCusType,
    String? fallbackCusTypeName,
    String? fallbackName,
    String? fallbackLocation,
    String? fallbackEmail,
    String? fallbackProfileImage,
    String? fallbackReferralCode,
  }) async {
    _sessionVersion++;
    _hasSavedSessionHint = true;
    _cachedVerifiedSession = null;
    final resolvedLedId = _normalizeUserId(response.ledId?.toString());
    final resolvedUserId = _firstNonEmpty(
      _normalizeUserId(response.userId?.toString()),
      _firstNonEmpty(
        resolvedLedId,
        _normalizeUserId(fallbackUserId),
      ),
    );
    final resolvedCid = _firstNonEmpty(response.cid, fallbackCid);
    final resolvedMobile = _firstNonEmpty(response.mobile, fallbackMobile);
    final resolvedFToken = _firstNonEmpty(response.fToken, fallbackFToken);
    final resolvedCusType = _firstNonEmpty(response.cusType, fallbackCusType);
    final resolvedCusTypeName = _firstNonEmpty(
      response.cusTypeName,
      fallbackCusTypeName,
    );
    final resolvedName = _firstNonEmpty(response.name, fallbackName);
    final responseLocation = response.location.trim().isNotEmpty
        ? response.location
        : response.city;
    final resolvedLocation = _firstNonEmpty(responseLocation, fallbackLocation);
    final resolvedEmail = _firstNonEmpty(response.email, fallbackEmail);
    final resolvedProfileImage = _firstNonEmpty(
      response.profileImage,
      fallbackProfileImage,
    );
    final resolvedReferralCode = _firstNonEmpty(
      response.referralCode,
      fallbackReferralCode,
    );
    final resolvedExpiryDate = response.expiryDate.trim();

    try {
      await Future.wait([
        if (resolvedUserId.isNotEmpty)
          _storage.write(key: _keyUserId, value: resolvedUserId),
        if (resolvedLedId.isNotEmpty)
          _storage.write(key: _keyLedId, value: resolvedLedId),
        if (resolvedCid.isNotEmpty)
          _storage.write(key: _keyCid, value: resolvedCid),
        if (resolvedMobile.isNotEmpty)
          _storage.write(key: _keyMobile, value: resolvedMobile),
        if (resolvedFToken.isNotEmpty)
          _storage.write(key: _keyFToken, value: resolvedFToken),
        _storage.write(key: _keyIsNewUser, value: isNewUser.toString()),
        if (resolvedCusType.isNotEmpty)
          _storage.write(key: _keyCusType, value: resolvedCusType),
        if (resolvedCusTypeName.isNotEmpty)
          _storage.write(key: _keyCusTypeName, value: resolvedCusTypeName),
        if (resolvedName.isNotEmpty)
          _storage.write(key: _keyUserName, value: resolvedName),
        if (resolvedLocation.isNotEmpty)
          _storage.write(key: _keyUserLocation, value: resolvedLocation),
        if (resolvedEmail.isNotEmpty)
          _storage.write(key: _keyUserEmail, value: resolvedEmail),
        if (resolvedProfileImage.isNotEmpty)
          _storage.write(key: _keyProfileImage, value: resolvedProfileImage),
        if (resolvedReferralCode.isNotEmpty)
          _storage.write(key: _keyReferralCode, value: resolvedReferralCode),
        if (resolvedExpiryDate.isNotEmpty)
          _storage.write(key: _keyExpiryDate, value: resolvedExpiryDate),
      ]);
    } on MissingPluginException {
      // Ignore in headless test environments where platform channels are absent.
    } on PlatformException {
      // Ignore storage write failures cleanly so verification flow does not crash.
    }
  }

  static String _normalizeMobile(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  static String _normalizeUserId(String? raw) {
    final trimmed = raw?.trim() ?? '';
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty ||
        trimmed == '0' ||
        lower == 'null' ||
        lower == 'undefined') {
      return '';
    }
    final numeric = int.tryParse(trimmed);
    if (numeric != null && numeric <= 0) {
      return '';
    }
    return trimmed;
  }

  static bool _isInvalidTypePlaceholder(String rawType) {
    final lower = rawType.toLowerCase();
    return lower == 'null' ||
        lower == 'undefined' ||
        lower == 'nan' ||
        lower.startsWith('invalid');
  }

  /// Validates and normalizes a category pair (`cus_type`, `cus_type_name`).
  /// Preserves the actual backend category ID and name for recognized Owner or
  /// Customer/Traveller categories, and returns `null` for empty, unknown, or
  /// corrupted values (never auto-mapping an unknown category to Customer).
  static Map<String, String>? normalizeValidCategory({
    String? cusType,
    String? cusTypeName,
  }) {
    final rawType = cusType?.trim() ?? '';
    final rawName = cusTypeName?.trim() ?? '';
    final normalizedName = rawName.toLowerCase();

    if (_isInvalidTypePlaceholder(rawType)) {
      return null;
    }

    final isOwnerName = normalizedName.contains('owner');
    final isCustomerName = normalizedName.contains('customer') ||
        normalizedName.contains('traveller') ||
        normalizedName.contains('traveler');

    if (isOwnerName) {
      return {
        'cus_type': (rawType.isNotEmpty && rawType != '0') ? rawType : '1',
        'cus_type_name': rawName,
      };
    }

    if (isCustomerName) {
      return {
        'cus_type': (rawType.isNotEmpty && rawType != '0') ? rawType : '2',
        'cus_type_name': rawName,
      };
    }

    if (rawName.isEmpty) {
      if (rawType == '1') {
        return const {'cus_type': '1', 'cus_type_name': 'Owner'};
      }
      if (rawType == '2') {
        return const {'cus_type': '2', 'cus_type_name': 'Customer'};
      }
    }

    return null;
  }

  /// Persists the confirmed category scoped to the verified account's mobile
  /// and/or user ID so explicit logout preserves returning-user role recognition
  /// without ever leaking across different accounts.
  static Future<void> saveAccountCategory({
    String? mobile,
    String? userId,
    required String cusType,
    required String cusTypeName,
  }) async {
    final normalized = normalizeValidCategory(
      cusType: cusType,
      cusTypeName: cusTypeName,
    );
    if (normalized == null) return;

    final normalizedMobile = _normalizeMobile(mobile ?? '');
    final normalizedUserId = _normalizeUserId(userId);
    if (normalizedMobile.isEmpty && normalizedUserId.isEmpty) return;

    final payload = jsonEncode({
      'cus_type': normalized['cus_type']!,
      'cus_type_name': normalized['cus_type_name']!,
      if (normalizedMobile.isNotEmpty) 'mobile': normalizedMobile,
      if (normalizedUserId.isNotEmpty) 'user_id': normalizedUserId,
    });

    try {
      await Future.wait([
        if (normalizedMobile.isNotEmpty)
          _storage.write(
            key: '$_accountCategoryMobilePrefix$normalizedMobile',
            value: payload,
          ),
        if (normalizedUserId.isNotEmpty)
          _storage.write(
            key: '$_accountCategoryUserIdPrefix$normalizedUserId',
            value: payload,
          ),
      ]);
    } on MissingPluginException {
      // Ignore in headless test environments.
    } on PlatformException {
      // Ignore storage write failures cleanly.
    }
  }

  static Map<String, String>? _decodeAccountCategory(
    String? rawPayload, {
    required String expectedMobile,
    required String expectedUserId,
    required bool enforceUserIdMatch,
  }) {
    if (rawPayload == null || rawPayload.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map) return null;

      final storedMobile = _normalizeMobile(decoded['mobile']?.toString() ?? '');
      final storedUserId = _normalizeUserId(decoded['user_id']?.toString());

      if (expectedMobile.isNotEmpty &&
          storedMobile.isNotEmpty &&
          storedMobile != expectedMobile) {
        return null;
      }
      if (enforceUserIdMatch &&
          expectedUserId.isNotEmpty &&
          storedUserId.isNotEmpty &&
          storedUserId != expectedUserId) {
        return null;
      }

      return normalizeValidCategory(
        cusType: decoded['cus_type']?.toString(),
        cusTypeName: decoded['cus_type_name']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Reads a previously saved category for the verified [mobile] / [userId] account.
  /// Matches by verified mobile number first (or user ID when reliable) and never
  /// rejects a matching verified mobile solely because the backend user ID changed.
  static Future<Map<String, String>?> readSavedCategoryForAccount({
    String? mobile,
    String? userId,
  }) async {
    final normalizedMobile = _normalizeMobile(mobile ?? '');
    final normalizedUserId = _normalizeUserId(userId);
    if (normalizedMobile.isEmpty && normalizedUserId.isEmpty) return null;

    if (normalizedMobile.isNotEmpty) {
      final byMobile = _decodeAccountCategory(
        await _safeRead('$_accountCategoryMobilePrefix$normalizedMobile'),
        expectedMobile: normalizedMobile,
        expectedUserId: normalizedUserId,
        enforceUserIdMatch: false,
      );
      if (byMobile != null) return byMobile;
    }

    if (normalizedUserId.isNotEmpty) {
      final byUid = _decodeAccountCategory(
        await _safeRead('$_accountCategoryUserIdPrefix$normalizedUserId'),
        expectedMobile: normalizedMobile,
        expectedUserId: normalizedUserId,
        enforceUserIdMatch: true,
      );
      if (byUid != null) return byUid;
    }

    return null;
  }

  /// Persists the selected role/category after role selection or category save.
  static Future<void> saveSelectedCategory({
    required String cusType,
    required String cusTypeName,
  }) async {
    _sessionVersion++;
    _hasSavedSessionHint = true;
    _cachedVerifiedSession = null;
    try {
      await Future.wait([
        _storage.write(key: _keyCusType, value: cusType),
        _storage.write(key: _keyCusTypeName, value: cusTypeName),
      ]);
    } on MissingPluginException {
      // Ignore in headless test environments.
    } on PlatformException {
      // Ignore storage write failures cleanly.
    }
  }

  /// Persists profile details updated during initial setup, editing, or fetch.
  /// Avoids overwriting stored fields with empty strings.
  static Future<void> saveProfileDetails({
    required String name,
    required String phone,
    required String location,
    String? email,
    String? avatarFilePath,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final trimmedLocation = location.trim();
    final trimmedEmail = email?.trim() ?? '';
    final trimmedAvatar = avatarFilePath?.trim() ?? '';

    try {
      await Future.wait([
        if (trimmedName.isNotEmpty)
          _storage.write(key: _keyUserName, value: trimmedName),
        if (trimmedPhone.isNotEmpty)
          _storage.write(key: _keyMobile, value: trimmedPhone),
        if (trimmedLocation.isNotEmpty)
          _storage.write(key: _keyUserLocation, value: trimmedLocation),
        if (trimmedEmail.isNotEmpty)
          _storage.write(key: _keyUserEmail, value: trimmedEmail),
        if (trimmedAvatar.isNotEmpty)
          _storage.write(key: _keyProfileImage, value: trimmedAvatar),
      ]);
    } on MissingPluginException {
      // Ignore in headless test environments.
    } on PlatformException {
      // Ignore storage write failures cleanly.
    }
  }

  /// Retrieves the verified user's stored `cid`, or `null` if missing.
  static Future<String?> getCid() async {
    final raw = (await _safeRead(_keyCid))?.trim() ?? '';
    return raw.isNotEmpty ? raw : null;
  }

  /// Retrieves the verified user's stored `user_id`, or `null` if missing/invalid.
  static Future<String?> getUserId() async {
    final normalized = _normalizeUserId(await _safeRead(_keyUserId));
    return normalized.isNotEmpty ? normalized : null;
  }

  /// Retrieves the verified user's stored `led_id` (`sm_main_form_2005.id`), or `null`.
  static Future<String?> getLedId() async {
    final normalized = _normalizeUserId(await _safeRead(_keyLedId));
    return normalized.isNotEmpty ? normalized : null;
  }

  /// Persists the verified user's `led_id` when supplied by profile/session APIs.
  static Future<void> saveLedId(String? ledId) async {
    final normalized = _normalizeUserId(ledId);
    if (normalized.isEmpty) return;
    try {
      await _storage.write(key: _keyLedId, value: normalized);
    } on MissingPluginException {
      // Ignore in headless test environments.
    } on PlatformException {
      // Ignore storage write failures cleanly.
    }
  }

  /// Retrieves the verified user's stored `f_token`, or `null` if missing.
  static Future<String?> getToken() async {
    final raw = (await _safeRead(_keyFToken))?.trim() ?? '';
    return raw.isNotEmpty ? raw : null;
  }

  /// Retrieves the verified user's normalized 10-digit mobile number, or `null` if missing.
  static Future<String?> getMobile() async {
    final raw = (await _safeRead(_keyMobile))?.trim() ?? '';
    if (raw.isEmpty) return null;
    final digits = _normalizeMobile(raw);
    return digits.isNotEmpty ? digits : null;
  }

  /// Returns `true` when required verified session credentials exist in secure storage.
  static Future<bool> hasValidSession({String? fallbackAppCid}) async {
    try {
      final token = await getToken();
      if (token == null || token.isEmpty) return false;
      final cid = (await getCid()) ?? (fallbackAppCid?.trim() ?? '');
      if (cid.isEmpty) return false;
      final userId = await getUserId();
      final mobile = await getMobile();
      return (userId != null && userId.isNotEmpty) ||
          (mobile != null && mobile.isNotEmpty);
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, String?>> readVerifiedSession() async {
    try {
      final results = await Future.wait([
        _safeRead(_keyUserId),
        _safeRead(_keyCid),
        _safeRead(_keyMobile),
        _safeRead(_keyFToken),
        _safeRead(_keyIsNewUser),
        _safeRead(_keyCusType),
        _safeRead(_keyCusTypeName),
        _safeRead(_keyUserName),
        _safeRead(_keyUserLocation),
        _safeRead(_keyUserEmail),
        _safeRead(_keyProfileImage),
        _safeRead(_keyReferralCode),
        _safeRead(_keyExpiryDate),
        _safeRead(_keyLedId),
      ]);
      final resolved = <String, String?>{
        'user_id': results[0],
        'cid': results[1],
        'mobile': results[2],
        'f_token': results[3],
        'is_new_user': results[4],
        'cus_type': results[5],
        'cus_type_name': results[6],
        'name': results[7],
        'location': results[8],
        'email': results[9],
        'profile_image': results[10],
        'referral_code': results[11],
        'expiry_date': results[12],
        'led_id': results[13],
      };
      _cachedVerifiedSession = resolved;
      return resolved;
    } catch (_) {
      return {};
    }
  }

  static Future<void> clearVerifiedSession() async {
    _sessionVersion++;
    _hasSavedSessionHint = false;
    _cachedVerifiedSession = const <String, String?>{};
    try {
      await Future.wait([
        _storage.delete(key: _keyUserId),
        _storage.delete(key: _keyLedId),
        _storage.delete(key: _keyCid),
        _storage.delete(key: _keyMobile),
        _storage.delete(key: _keyFToken),
        _storage.delete(key: _keyIsNewUser),
        _storage.delete(key: _keyCusType),
        _storage.delete(key: _keyCusTypeName),
        _storage.delete(key: _keyUserName),
        _storage.delete(key: _keyUserLocation),
        _storage.delete(key: _keyUserEmail),
        _storage.delete(key: _keyProfileImage),
        _storage.delete(key: _keyReferralCode),
        _storage.delete(key: _keyExpiryDate),
      ]);
    } on MissingPluginException {
      // Ignore in headless test environments.
    } on PlatformException {
      // Ignore cleanup errors.
    }
  }
}
