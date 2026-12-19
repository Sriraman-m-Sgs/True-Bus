import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/models/login_response_model.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';

enum UserRole { traveller, owner }

enum OtpChannel { whatsapp, sms }

enum VerificationPhase { idle, dispersal, floating, converging, success }

/// Holds authentication flow state across Login, OTP Verification, and Role Selection.
class AuthProvider extends ChangeNotifier {
  // Mobile & referral input state
  String _mobileNumber = '';
  bool _hasReferralCode = false;
  String _referralCode = '';

  // Request lifecycle & error state
  bool _isLoading = false;
  String? _errorMessage;

  // OTP flow state
  OtpChannel _selectedChannel = OtpChannel.sms;
  String _otp = '';
  int _secondsRemaining = 35;
  VerificationPhase _verificationPhase = VerificationPhase.idle;
  Timer? _countdownTimer;

  // Auth response & role state
  LoginResponseModel? _loginResponse;
  VerifyOtpResponseModel? _verifyOtpResponse;
  Map<String, dynamic>? _authResponse;
  bool _isAuthenticated = false;
  String? _userId;
  String? _cid;
  String? _fToken;
  bool _isNewUser = true;
  UserRole _selectedRole = UserRole.traveller;
  List<CategoryItem> _categories = const [];
  bool _isCategoryLoading = false;
  bool _isCategorySaving = false;
  bool _isSessionRestoring = false;
  Future<bool>? _restoreSessionInFlight;
  String? _categoryErrorMessage;
  String? _selectedCategoryValue;
  String? _selectedCategoryName;

  String get mobileNumber => _mobileNumber;
  String get formattedPhoneNumber =>
      _mobileNumber.isEmpty ? '' : '+91 $_mobileNumber';
  bool get hasReferralCode => _hasReferralCode;
  String get referralCode => _referralCode;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  OtpChannel get selectedChannel => _selectedChannel;
  String get otp => _otp;
  int get secondsRemaining => _secondsRemaining;
  bool get isResendEnabled => _secondsRemaining <= 0;
  VerificationPhase get verificationPhase => _verificationPhase;

  LoginResponseModel? get loginResponse => _loginResponse;
  VerifyOtpResponseModel? get verifyOtpResponse => _verifyOtpResponse;
  Map<String, dynamic>? get authResponse => _authResponse;
  bool get isAuthenticated => _isAuthenticated;
  String? get userId => _userId;
  String? get cid => _cid;
  String? get fToken => _fToken;
  bool get isNewUser => _isNewUser;
  UserRole get selectedRole => _selectedRole;
  List<CategoryItem> get categories => _categories;
  bool get isCategoryLoading => _isCategoryLoading;
  bool get isCategorySaving => _isCategorySaving;
  bool get isSessionRestoring => _isSessionRestoring;
  String? get categoryErrorMessage => _categoryErrorMessage;
  String? get selectedCategoryValue => _selectedCategoryValue;
  String? get selectedCategoryName => _selectedCategoryName;
  bool get hasSavedCategory =>
      AuthStorageService.normalizeValidCategory(
        cusType: _selectedCategoryValue,
        cusTypeName: _selectedCategoryName,
      ) !=
      null;

  bool get welcomeBonusGiven => _verifyOtpResponse?.welcomeBonusGiven ?? false;
  int get welcomeCoins => _verifyOtpResponse?.welcomeCoins ?? 0;
  int get coinsBalance => _verifyOtpResponse?.coinsBalance ?? 0;
  int get validityDays => _verifyOtpResponse?.validityDays ?? 0;
  String get expiryDate => _verifyOtpResponse?.expiryDate ?? '';
  int get daysLeft => _verifyOtpResponse?.daysLeft ?? 0;
  bool get coinsExpired => _verifyOtpResponse?.coinsExpired ?? false;

  static String sanitizePhone(String raw) {
    return raw.trim().replaceAll(RegExp(r'\D'), '');
  }

  static bool isValidIndianMobile(String sanitizedPhone) {
    return sanitizedPhone.length == 10 &&
        RegExp(r'^[5-9]').hasMatch(sanitizedPhone);
  }

  static bool isDeveloperBypassNumber(String sanitizedPhone) {
    return sanitizedPhone == '8888888888';
  }

  static UserRole resolveUserRole({String? cusType, String? cusTypeName}) {
    final normalizedType = cusType?.trim() ?? '';
    final normalizedName = cusTypeName?.trim().toLowerCase() ?? '';
    if (normalizedType == '1' || normalizedName.contains('owner')) {
      return UserRole.owner;
    }
    return UserRole.traveller;
  }

  static bool isTokenExpired(String? expiryDateRaw) {
    final raw = expiryDateRaw?.trim() ?? '';
    if (raw.isEmpty) return false;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return false;
    return parsed.isBefore(DateTime.now());
  }

  static bool isUnauthorizedErrorMessage(String message) {
    final normalized = message.trim().toLowerCase();
    return normalized.contains('expired') ||
        normalized.contains('unauthorized') ||
        normalized.contains('invalid token') ||
        normalized.contains('token invalid');
  }

  void setMobileNumber(String rawValue) {
    final sanitized = sanitizePhone(rawValue);
    final shouldClearError = _errorMessage != null;
    if (_mobileNumber == sanitized && !shouldClearError) return;
    _mobileNumber = sanitized;
    if (shouldClearError) {
      _errorMessage = null;
    }
    notifyListeners();
  }

  void setHasReferralCode(bool value) {
    if (_hasReferralCode == value) return;
    _hasReferralCode = value;
    if (!value) {
      _referralCode = '';
    }
    notifyListeners();
  }

  void setReferralCode(String value) {
    if (_referralCode == value) return;
    _referralCode = value;
    notifyListeners();
  }

  void setSelectedChannel(OtpChannel channel) {
    if (_selectedChannel == channel) return;
    _selectedChannel = channel;
    notifyListeners();
  }

  void setSelectedRole(UserRole role) {
    final matchingCategory = _findCategoryForRole(role);
    final nextValue = matchingCategory?.value;
    final nextName = matchingCategory?.name;
    if (_selectedRole == role &&
        _selectedCategoryValue == nextValue &&
        _selectedCategoryName == nextName) {
      return;
    }
    _selectedRole = role;
    if (matchingCategory != null) {
      _selectedCategoryValue = nextValue;
      _selectedCategoryName = nextName;
    }
    notifyListeners();
  }

  CategoryItem? _findCategoryForRole(UserRole role) {
    for (final item in _categories) {
      if (item.toUserRole == role) return item;
    }
    return null;
  }

  void selectCategory(CategoryItem category) {
    final mappedRole = category.toUserRole;
    debugPrint(
      'Category Selected: {"value": "${category.value}", "name": "${category.name}", "role": "${mappedRole.name}"}',
    );
    if (_selectedCategoryValue == category.value &&
        _selectedCategoryName == category.name &&
        _selectedRole == mappedRole) {
      return;
    }
    _selectedCategoryValue = category.value;
    _selectedCategoryName = category.name;
    _selectedRole = mappedRole;
    notifyListeners();
  }

  String _firstNonEmptyString(Iterable<String?> candidates) {
    for (final candidate in candidates) {
      final trimmed = candidate?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  /// Fetches role categories from the Category List API (`type: 2503`).
  Future<void> fetchRoleCategories({bool forceRefresh = false}) async {
    if (_isCategoryLoading) return;
    if (_categories.isNotEmpty && !forceRefresh) return;

    _isCategoryLoading = true;
    _categoryErrorMessage = null;
    notifyListeners();

    try {
      String resolvedCid = _firstNonEmptyString([
        await AuthStorageService.getCid(),
        _cid,
        _verifyOtpResponse?.cid,
        _loginResponse?.cid,
      ]);
      if (resolvedCid.isEmpty) {
        if (_isAuthenticated) {
          throw const UnauthorizedApiException(
            'Session credentials are missing. Please log in again.',
          );
        }
        resolvedCid = ApiConfig.cid;
      }

      final response = await AuthApiService.fetchCategoryList(cid: resolvedCid);
      if (!response.error && response.data.isNotEmpty) {
        _categories = response.data;
        final matching =
            _findCategoryForRole(_selectedRole) ?? _categories.first;
        _selectedCategoryValue = matching.value;
        _selectedCategoryName = matching.name;
        _selectedRole = matching.toUserRole;
      } else {
        _categoryErrorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load categories.';
      }
    } on AuthApiException catch (e) {
      _categoryErrorMessage = e.message;
      debugPrint('Category API Error: ${e.message}');
    } catch (e) {
      _categoryErrorMessage = 'Unable to load categories right now.';
      debugPrint('Category API Error: $e');
    } finally {
      _isCategoryLoading = false;
      notifyListeners();
    }
  }

  /// Saves the selected role category via Category Save API (`type: 2503`, `action: save`).
  Future<bool> saveSelectedCategory({String? fallbackPhone}) async {
    if (_isCategorySaving) return false;

    final storedMobile = (await AuthStorageService.getMobile()) ?? '';
    final digits = sanitizePhone(fallbackPhone ?? '');
    final fallbackMobile = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
    final resolvedMobile = _firstNonEmptyString([
      _mobileNumber,
      fallbackMobile,
      storedMobile,
    ]);

    if (isDeveloperBypassNumber(resolvedMobile)) {
      _categoryErrorMessage = null;
      notifyListeners();
      return true;
    }

    final storedToken = await AuthStorageService.getToken();
    final storedUserId = await AuthStorageService.getUserId();
    final storedCid = await AuthStorageService.getCid();

    final resolvedCategoryId =
        _selectedCategoryValue ?? (_selectedRole == UserRole.owner ? '1' : '2');
    final resolvedToken = _isAuthenticated
        ? _firstNonEmptyString([
            storedToken,
            _fToken,
            _verifyOtpResponse?.fToken,
          ])
        : _firstNonEmptyString([storedToken]);
    final resolvedUserId = _firstNonEmptyString([
      storedUserId,
      _userId,
      _verifyOtpResponse?.userId?.toString(),
    ]);
    final resolvedCid = _firstNonEmptyString([
      storedCid,
      _cid,
      _verifyOtpResponse?.cid,
    ]);

    if (!isValidIndianMobile(resolvedMobile)) {
      _categoryErrorMessage =
          'Verified mobile number is unavailable. Please log in again.';
      notifyListeners();
      return false;
    }

    if (resolvedToken.isEmpty || resolvedCid.isEmpty) {
      _categoryErrorMessage =
          'Authentication session token is missing. Please log in again.';
      notifyListeners();
      return false;
    }

    _userId = resolvedUserId.isNotEmpty ? resolvedUserId : _userId;
    _cid = resolvedCid;
    _fToken = resolvedToken;
    _mobileNumber = resolvedMobile;

    _isCategorySaving = true;
    _categoryErrorMessage = null;
    notifyListeners();

    try {
      final response = await AuthApiService.saveCategory(
        cid: resolvedCid,
        mobile: resolvedMobile,
        token: resolvedToken,
        categoryId: resolvedCategoryId,
      );

      if (response.error) {
        _categoryErrorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to save selected category.';
        debugPrint('Category Save API Error: $_categoryErrorMessage');
        if (isUnauthorizedErrorMessage(_categoryErrorMessage!)) {
          await logout();
        }
        return false;
      }

      final fallbackCategoryName = _selectedCategoryName ??
          (_selectedRole == UserRole.owner ? 'Owner' : 'Customer');
      final returnedOrSelectedId =
          response.cat.isNotEmpty ? response.cat : resolvedCategoryId;
      final returnedOrSelectedName =
          response.catName.isNotEmpty ? response.catName : fallbackCategoryName;
      final normalizedSaved = AuthStorageService.normalizeValidCategory(
        cusType: returnedOrSelectedId,
        cusTypeName: returnedOrSelectedName,
      );
      final persistedCategoryId =
          normalizedSaved?['cus_type'] ?? returnedOrSelectedId;
      final persistedCategoryName =
          normalizedSaved?['cus_type_name'] ?? returnedOrSelectedName;

      _selectedCategoryValue = persistedCategoryId;
      _selectedCategoryName = persistedCategoryName;
      _selectedRole = resolveUserRole(
        cusType: persistedCategoryId,
        cusTypeName: persistedCategoryName,
      );

      await AuthStorageService.saveSelectedCategory(
        cusType: persistedCategoryId,
        cusTypeName: persistedCategoryName,
      );
      await AuthStorageService.saveAccountCategory(
        mobile: resolvedMobile,
        userId: _userId,
        cusType: persistedCategoryId,
        cusTypeName: persistedCategoryName,
      );
      debugPrint(
        'Category Save persisted: cus_type=$persistedCategoryId | cus_type_name=$persistedCategoryName',
      );

      return true;
    } on UnauthorizedApiException catch (e) {
      _categoryErrorMessage = e.message;
      debugPrint('Category Save API Error: ${e.message}');
      await logout();
      return false;
    } on AuthApiException catch (e) {
      _categoryErrorMessage = e.message;
      debugPrint('Category Save API Error: ${e.message}');
      return false;
    } catch (e) {
      _categoryErrorMessage = 'Unable to save category right now.';
      debugPrint('Category Save API Error: $e');
      return false;
    } finally {
      _isCategorySaving = false;
      notifyListeners();
    }
  }

  /// Restores a previously verified user session from [AuthStorageService].
  /// Returns `true` when required locally stored credentials are present.
  ///
  /// Note: `expiry_date` in `VerifyOtpResponseModel` is grouped with welcome-coin
  /// validity (`welcome_coins`, `validity_days`, `coins_expired`) and is NOT
  /// treated as authentication-token expiration.
  Future<bool> restoreSession() {
    if (_restoreSessionInFlight != null) {
      return _restoreSessionInFlight!;
    }
    final future = _performRestoreSession();
    _restoreSessionInFlight = future;
    return future;
  }

  Future<bool> _performRestoreSession() async {
    _isSessionRestoring = true;
    notifyListeners();

    try {
      final session = await AuthStorageService.readVerifiedSession();
      final token = session['f_token']?.trim() ?? '';
      final userId = session['user_id']?.trim() ?? '';
      final rawMobile = session['mobile']?.trim() ?? '';
      final digits = sanitizePhone(rawMobile);
      final normalizedMobile =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;

      final storedCid = session['cid']?.trim() ?? '';
      final effectiveCid = storedCid.isNotEmpty ? storedCid : ApiConfig.cid;

      if (token.isEmpty ||
          effectiveCid.isEmpty ||
          (userId.isEmpty && digits.isEmpty)) {
        _isAuthenticated = false;
        return false;
      }

      final cusType = session['cus_type']?.trim() ?? '';
      final cusTypeName = session['cus_type_name']?.trim() ?? '';
      final storedName = session['name']?.trim() ?? '';
      final storedLocation = session['location']?.trim() ?? '';
      final storedEmail = session['email']?.trim() ?? '';
      final storedAvatar = session['profile_image']?.trim() ?? '';

      _userId = userId.isNotEmpty ? userId : null;
      _cid = effectiveCid;
      _fToken = token;
      _mobileNumber = normalizedMobile;
      _isNewUser = session['is_new_user'] == 'true';
      final normalizedRestored = AuthStorageService.normalizeValidCategory(
        cusType: cusType,
        cusTypeName: cusTypeName,
      );
      _selectedCategoryValue = normalizedRestored?['cus_type'];
      _selectedCategoryName = normalizedRestored?['cus_type_name'];
      _selectedRole = resolveUserRole(
        cusType: _selectedCategoryValue,
        cusTypeName: _selectedCategoryName,
      );
      _isAuthenticated = true;

      final formattedPhone =
          normalizedMobile.isNotEmpty ? '+91 $normalizedMobile' : '';
      if (storedName.isNotEmpty ||
          storedLocation.isNotEmpty ||
          storedEmail.isNotEmpty ||
          storedAvatar.isNotEmpty) {
        UserProfileService.updateProfile(
          name: storedName,
          phone: formattedPhone,
          location: storedLocation,
          email: storedEmail.isNotEmpty ? storedEmail : null,
          avatarFilePath: storedAvatar.isNotEmpty ? storedAvatar : null,
        );
      } else if (formattedPhone.isNotEmpty) {
        UserProfileService.setPhone(formattedPhone);
      }

      return true;
    } catch (_) {
      _isAuthenticated = false;
      return false;
    } finally {
      _restoreSessionInFlight = null;
      _isSessionRestoring = false;
      notifyListeners();
    }
  }

  /// Clears the persisted session, token, and in-memory auth/profile state.
  Future<void> logout() async {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    UserProfileService.reset();

    _mobileNumber = '';
    _hasReferralCode = false;
    _referralCode = '';
    _isLoading = false;
    _errorMessage = null;
    _otp = '';
    _secondsRemaining = 35;
    _verificationPhase = VerificationPhase.idle;
    _loginResponse = null;
    _verifyOtpResponse = null;
    _authResponse = null;
    _isAuthenticated = false;
    _userId = null;
    _cid = null;
    _fToken = null;
    _isNewUser = true;
    _selectedRole = UserRole.traveller;
    _categories = const [];
    _isCategoryLoading = false;
    _isCategorySaving = false;
    _categoryErrorMessage = null;
    _selectedCategoryValue = null;
    _selectedCategoryName = null;
    notifyListeners();

    await AuthStorageService.clearVerifiedSession();
  }

  void setErrorMessage(String? message) {
    if (_errorMessage == message) return;
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    setErrorMessage(null);
  }

  void setVerificationPhase(VerificationPhase phase) {
    if (_verificationPhase == phase) return;
    _verificationPhase = phase;
    notifyListeners();
  }

  void setOtp(String value) {
    final sanitized = value.replaceAll(RegExp(r'\D'), '');
    if (_otp == sanitized && _errorMessage == null) return;
    _otp = sanitized;
    if (_errorMessage != null) {
      _errorMessage = null;
    }
    notifyListeners();
  }

  void setAuthResponse(Map<String, dynamic>? response) {
    _authResponse = response;
    if (response != null) {
      _userId = response['user_id']?.toString();
      _cid = response['cid']?.toString();
      _fToken = response['f_token']?.toString();
      _isNewUser = response['is_new_user'] == true;
      final responseMobile = response['mobile']?.toString();
      if (responseMobile != null && responseMobile.isNotEmpty) {
        _mobileNumber = sanitizePhone(responseMobile);
      }
    }
    notifyListeners();
  }

  void startOtpSession({int countdownSeconds = 35}) {
    _otp = '';
    _errorMessage = null;
    _isLoading = false;
    _isAuthenticated = false;
    _verifyOtpResponse = null;
    _categories = const [];
    _selectedCategoryValue = null;
    _selectedCategoryName = null;
    _selectedRole = UserRole.traveller;
    _categoryErrorMessage = null;
    _verificationPhase = VerificationPhase.idle;
    startCountdown(seconds: countdownSeconds);
  }

  void startCountdown({int seconds = 35}) {
    _countdownTimer?.cancel();
    _secondsRemaining = seconds;
    notifyListeners();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        _secondsRemaining--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
  }

  void stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void _applyLoginResponse(
    LoginResponseModel response, {
    String? fallbackPhone,
  }) {
    _loginResponse = response;
    _authResponse = response.rawJson;
    _userId = response.userId?.toString();
    _cid = response.cid;
    _fToken = response.fToken;
    _isNewUser = response.isNewUser;
    _selectedCategoryValue = null;
    _selectedCategoryName = null;
    _selectedRole = UserRole.traveller;

    final resolvedMobile = response.mobile.isNotEmpty
        ? sanitizePhone(response.mobile)
        : (fallbackPhone ?? _mobileNumber);
    if (resolvedMobile.isNotEmpty) {
      _mobileNumber = resolvedMobile;
    }
  }

  /// Validates mobile input and sends the login API request via [AuthApiService].
  /// Returns `null` if invalid, loading, or backend/network error; `'bypass'`
  /// for developer bypass `8888888888`; or `'otp'` when login succeeds.
  Future<String?> submitMobileNumber(String rawInput) async {
    if (_isLoading) return null;

    final phone = sanitizePhone(rawInput);
    _mobileNumber = phone;

    if (!isValidIndianMobile(phone)) {
      _errorMessage = 'enter a valid phone number';
      notifyListeners();
      return null;
    }

    if (isDeveloperBypassNumber(phone)) {
      _errorMessage = null;
      _isAuthenticated = false;
      UserProfileService.setPhone('+91 $phone');
      notifyListeners();
      return 'bypass';
    }

    _errorMessage = null;
    _isAuthenticated = false;
    _loginResponse = null;
    _verifyOtpResponse = null;
    _authResponse = null;
    _userId = null;
    _cid = null;
    _fToken = null;
    _selectedCategoryValue = null;
    _selectedCategoryName = null;
    _selectedRole = UserRole.traveller;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await AuthApiService.loginWithMobile(
        mobile: phone,
        referralCode: _hasReferralCode ? _referralCode : '',
      );

      if (response.error) {
        _loginResponse = response;
        _authResponse = response.rawJson;
        _errorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to log in. Please try again.';
        return null;
      }

      _applyLoginResponse(response, fallbackPhone: phone);
      await AuthStorageService.clearVerifiedSession();
      UserProfileService.setPhone('+91 $_mobileNumber');
      return 'otp';
    } on AuthApiException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Unable to log in right now. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Resend OTP is pending a dedicated backend API confirmation.
  /// Avoids re-calling Login API (`type: 2500`) or TextBee/WhatsApp gateways.
  Future<bool> resendOtp(String phoneNumber) async {
    if (_secondsRemaining > 0 || _isLoading) return false;

    _otp = '';
    _errorMessage = 'Resend OTP API is pending backend confirmation.';
    notifyListeners();
    return false;
  }

  /// Verifies the entered 6-digit OTP via [AuthApiService.verifyLoginOtp].
  Future<bool> verifyOtp(String phoneNumber, {String? otpOverride}) async {
    final code = (otpOverride ?? _otp).trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _isAuthenticated = false;
      _errorMessage = 'Please enter a valid 6-digit OTP.';
      notifyListeners();
      return false;
    }

    final digits = sanitizePhone(phoneNumber);
    final fallbackMobile = digits.length > 10
        ? digits.substring(digits.length - 10)
        : digits;
    final resolvedMobile = _mobileNumber.isNotEmpty
        ? _mobileNumber
        : fallbackMobile;
    final resolvedCid = _firstNonEmptyString([
      _cid,
      _loginResponse?.cid,
      ApiConfig.cid,
    ]);
    final resolvedToken = _firstNonEmptyString([
      _fToken,
      _loginResponse?.fToken,
    ]);

    if (!isValidIndianMobile(resolvedMobile)) {
      _isAuthenticated = false;
      _errorMessage = 'Verified mobile number is unavailable. Please log in again.';
      notifyListeners();
      return false;
    }

    if (resolvedToken.isEmpty || resolvedCid.isEmpty) {
      _isAuthenticated = false;
      _errorMessage =
          'Authentication session token is missing. Please log in again.';
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final response = await AuthApiService.verifyLoginOtp(
        cid: resolvedCid,
        mobile: resolvedMobile,
        enteredOtp: code,
        fToken: resolvedToken,
      );

      if (response.error) {
        _isAuthenticated = false;
        _verifyOtpResponse = response;
        _errorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Invalid verification code. Please check and try again.';
        return false;
      }

      _isAuthenticated = true;
      _verifyOtpResponse = response;
      _authResponse = response.rawJson;
      _userId = response.userId?.toString() ?? _userId;
      _cid = response.cid.isNotEmpty ? response.cid : resolvedCid;
      _fToken = response.fToken.isNotEmpty ? response.fToken : resolvedToken;
      if (response.mobile.isNotEmpty) {
        final digits = sanitizePhone(response.mobile);
        _mobileNumber =
            digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      } else if (resolvedMobile.isNotEmpty) {
        _mobileNumber = resolvedMobile;
      }

      final backendCategory =
          AuthStorageService.normalizeValidCategory(
            cusType: response.cusType,
            cusTypeName: response.cusTypeName,
          ) ??
          AuthStorageService.normalizeValidCategory(
            cusType: _loginResponse?.cusType,
            cusTypeName: _loginResponse?.cusTypeName,
          );

      Map<String, String>? resolvedCategory = backendCategory;
      if (backendCategory != null) {
        // Backend is source of truth: keep account-scoped local storage synced.
        await AuthStorageService.saveAccountCategory(
          mobile: _mobileNumber,
          userId: _userId,
          cusType: backendCategory['cus_type']!,
          cusTypeName: backendCategory['cus_type_name']!,
        );
      } else {
        // Fallback to account-scoped category persisted after an earlier 2503 save.
        resolvedCategory = await AuthStorageService.readSavedCategoryForAccount(
          mobile: _mobileNumber,
          userId: _userId,
        );
        if (resolvedCategory != null) {
          // Keep current user_id & mobile keys synced if backend user_id changed.
          await AuthStorageService.saveAccountCategory(
            mobile: _mobileNumber,
            userId: _userId,
            cusType: resolvedCategory['cus_type']!,
            cusTypeName: resolvedCategory['cus_type_name']!,
          );
        }
      }

      final resolvedCusType = resolvedCategory?['cus_type'] ?? '';
      final resolvedCusTypeName = resolvedCategory?['cus_type_name'] ?? '';
      final resolvedName = response.name.isNotEmpty
          ? response.name
          : (_loginResponse?.name ?? '');
      final resolvedProfileImage = response.profileImage.isNotEmpty
          ? response.profileImage
          : (_loginResponse?.profileImage ?? '');
      final resolvedReferralCode = response.referralCode.isNotEmpty
          ? response.referralCode
          : (_loginResponse?.referralCode ?? '');

      if (resolvedCategory != null) {
        _selectedCategoryValue = resolvedCusType;
        _selectedCategoryName = resolvedCusTypeName;
        _selectedRole = resolveUserRole(
          cusType: resolvedCusType,
          cusTypeName: resolvedCusTypeName,
        );
      } else {
        _selectedCategoryValue = null;
        _selectedCategoryName = null;
        _selectedRole = UserRole.traveller;
      }

      debugPrint(
        'Auth verifyOtp category: source=${backendCategory != null ? 'backend' : (resolvedCategory != null ? 'local' : 'none')} | cus_type=$resolvedCusType | role=${_selectedRole.name}',
      );

      await AuthStorageService.saveVerifiedSession(
        response,
        isNewUser: _isNewUser,
        fallbackUserId: _userId,
        fallbackCid: _cid,
        fallbackMobile: _mobileNumber,
        fallbackFToken: _fToken,
        fallbackCusType: resolvedCusType,
        fallbackCusTypeName: resolvedCusTypeName,
        fallbackName: resolvedName,
        fallbackProfileImage: resolvedProfileImage,
        fallbackReferralCode: resolvedReferralCode,
      );
      if (resolvedName.isNotEmpty || resolvedProfileImage.isNotEmpty) {
        UserProfileService.updateProfile(
          name: resolvedName,
          phone: '+91 $_mobileNumber',
          location: UserProfileService.profile.value.location,
          avatarFilePath:
              resolvedProfileImage.isNotEmpty ? resolvedProfileImage : null,
        );
      } else {
        UserProfileService.setPhone('+91 $_mobileNumber');
      }
      return true;
    } on AuthApiException catch (e) {
      _isAuthenticated = false;
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _isAuthenticated = false;
      _errorMessage = 'Unable to verify OTP right now. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void beginVerification() {
    _isLoading = true;
    _verificationPhase = VerificationPhase.dispersal;
    _errorMessage = null;
    notifyListeners();
  }

  void startFloatingPhase() {
    _verificationPhase = VerificationPhase.floating;
    notifyListeners();
  }

  void startConvergingPhase() {
    _verificationPhase = VerificationPhase.converging;
    notifyListeners();
  }

  void completeVerificationSuccess() {
    _isLoading = false;
    _verificationPhase = VerificationPhase.success;
    notifyListeners();
  }

  void failVerification(String message) {
    _isLoading = false;
    _verificationPhase = VerificationPhase.idle;
    _otp = '';
    _errorMessage = message;
    notifyListeners();
  }

  void resetVerificationState() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _otp = '';
    _errorMessage = null;
    _isLoading = false;
    _isAuthenticated = false;
    _verifyOtpResponse = null;
    _verificationPhase = VerificationPhase.idle;
    _secondsRemaining = 35;
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
