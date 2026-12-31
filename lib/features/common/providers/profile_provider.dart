import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';

/// Shared user profile state across Traveller, Owner, and Profile screens.
/// Synchronizes with [UserProfileService.profile] and integrates Pincode Lookup
/// (`type: 2507`) and Profile Insert/Update (`type: 2510`).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider() {
    UserProfileService.profile.addListener(_onExternalProfileChanged);
  }

  bool _isPincodeLoading = false;
  String? _pincodeErrorMessage;
  List<String> _availableAreas = const [];
  String? _lastLookedUpPincode;
  bool _pincodeLookupSucceeded = false;

  bool _isSavingProfile = false;
  String? _profileSaveErrorMessage;

  bool _isProfileLoading = false;
  String? _profileErrorMessage;
  Future<bool>? _fetchProfileInFlight;

  UserProfile get profile => UserProfileService.profile.value;

  String get displayName =>
      profile.name.isNotEmpty ? profile.name : 'True Travels User';

  String get firstName {
    final trimmed = profile.name.trim();
    if (trimmed.isEmpty) return 'User';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get phone =>
      profile.phone.isNotEmpty ? profile.phone : 'Not provided';

  String get location =>
      profile.location.isNotEmpty ? profile.location : 'Not set';

  String get email =>
      profile.email.isNotEmpty ? profile.email : 'Not provided';

  String get pincode => profile.pincode;
  String get city => profile.city;
  String get district => profile.district;
  String get state => profile.state;
  String get area => profile.area;
  String get address => profile.address;
  String get imageUrl => profile.imageUrl;
  int? get profilePercent => profile.profilePercent;
  bool get profileDone => profile.profileDone;

  String get districtCityDisplay {
    if (profile.district.isEmpty) return profile.city;
    if (profile.city.isEmpty) return profile.district;
    if (profile.district.toLowerCase() == profile.city.toLowerCase()) {
      return profile.city;
    }
    return '${profile.district} / ${profile.city}';
  }

  bool get isPincodeLoading => _isPincodeLoading;
  String? get pincodeErrorMessage => _pincodeErrorMessage;
  List<String> get availableAreas => _availableAreas;
  String? get lastLookedUpPincode => _lastLookedUpPincode;
  bool get isSavingProfile => _isSavingProfile;
  String? get profileSaveErrorMessage => _profileSaveErrorMessage;
  bool get isProfileLoading => _isProfileLoading;
  String? get profileErrorMessage => _profileErrorMessage;

  String get initials {
    final parts = profile.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TT';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void setPhone(String phone) {
    UserProfileService.setPhone(phone);
  }

  void selectArea(String? selectedArea) {
    final nextArea = selectedArea?.trim() ?? '';
    UserProfileService.updateLocationDetails(
      pincode: profile.pincode,
      city: profile.city,
      district: profile.district,
      state: profile.state,
      area: nextArea,
    );
  }

  /// Clears stale location fields whenever pincode changes or lookup resets.
  void clearLocationLookup({String pincode = ''}) {
    _lastLookedUpPincode = null;
    _pincodeLookupSucceeded = false;
    _pincodeErrorMessage = null;
    _availableAreas = const [];
    UserProfileService.updateLocationDetails(
      pincode: pincode,
      city: '',
      district: '',
      state: '',
      area: '',
    );
    notifyListeners();
  }

  /// Looks up District / City, State, and dynamic areas for a 6-digit [rawPincode]
  /// (`type: 2507`). Clears stale location data before querying and prevents
  /// duplicate calls for an unchanged valid pincode.
  Future<bool> lookupPincode(
    String rawPincode, {
    String? cid,
    bool force = false,
  }) async {
    final normalized = rawPincode.trim();
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(normalized)) {
      _lastLookedUpPincode = null;
      _pincodeLookupSucceeded = false;
      _availableAreas = const [];
      _pincodeErrorMessage = 'Please enter a valid 6-digit Indian pincode.';
      UserProfileService.updateLocationDetails(
        pincode: normalized,
        city: '',
        district: '',
        state: '',
        area: '',
      );
      notifyListeners();
      return false;
    }

    if (!force &&
        normalized == _lastLookedUpPincode &&
        (_isPincodeLoading || _pincodeLookupSucceeded)) {
      return _pincodeLookupSucceeded;
    }

    _lastLookedUpPincode = normalized;
    _pincodeLookupSucceeded = false;
    _isPincodeLoading = true;
    _pincodeErrorMessage = null;
    _availableAreas = const [];
    UserProfileService.updateLocationDetails(
      pincode: normalized,
      city: '',
      district: '',
      state: '',
      area: '',
    );
    notifyListeners();

    try {
      final response = await AuthApiService.lookupPincode(
        cid: cid,
        pincode: normalized,
      );

      // Ignore out-of-order responses if pincode changed mid-flight.
      if (_lastLookedUpPincode != normalized) {
        return false;
      }

      if (response.error || response.data == null) {
        _pincodeLookupSucceeded = false;
        _availableAreas = const [];
        _pincodeErrorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to find details for this pincode.';
        UserProfileService.updateLocationDetails(
          pincode: normalized,
          city: '',
          district: '',
          state: '',
          area: '',
        );
        return false;
      }

      final data = response.data!;
      final resolvedPincode =
          data.pincode.isNotEmpty ? data.pincode : normalized;
      _availableAreas = data.areas;
      _pincodeLookupSucceeded = true;
      UserProfileService.updateLocationDetails(
        pincode: resolvedPincode,
        city: data.city,
        district: data.district,
        state: data.state,
        area: '',
      );
      return true;
    } on AuthApiException catch (e) {
      if (_lastLookedUpPincode != normalized) return false;
      _pincodeLookupSucceeded = false;
      _availableAreas = const [];
      _pincodeErrorMessage = e.message;
      UserProfileService.updateLocationDetails(
        pincode: normalized,
        city: '',
        district: '',
        state: '',
        area: '',
      );
      return false;
    } catch (_) {
      if (_lastLookedUpPincode != normalized) return false;
      _pincodeLookupSucceeded = false;
      _availableAreas = const [];
      _pincodeErrorMessage = 'Unable to look up pincode right now.';
      UserProfileService.updateLocationDetails(
        pincode: normalized,
        city: '',
        district: '',
        state: '',
        area: '',
      );
      return false;
    } finally {
      if (_lastLookedUpPincode == normalized) {
        _isPincodeLoading = false;
        notifyListeners();
      }
    }
  }

  /// Fetches the authenticated user's profile (`type: 2511`) and hydrates
  /// [ProfileProvider], [UserProfileService], [AuthStorageService], and [AuthProvider].
  /// Deduplicates concurrent calls, skips when no valid session exists, and never
  /// overwrites valid local values with empty/null server fields.
  Future<bool> fetchProfile({
    required AuthProvider authProvider,
    bool force = false,
  }) {
    if (_fetchProfileInFlight != null) {
      return _fetchProfileInFlight!;
    }
    if (_isProfileLoading && !force) {
      return Future<bool>.value(false);
    }

    final future = _performFetchProfile(authProvider: authProvider);
    _fetchProfileInFlight = future;
    return future;
  }

  Future<bool> _performFetchProfile({
    required AuthProvider authProvider,
  }) async {
    try {
      final storedToken = (await AuthStorageService.getToken())?.trim() ?? '';
      final storedCid = (await AuthStorageService.getCid())?.trim() ?? '';
      final storedMobile = (await AuthStorageService.getMobile())?.trim() ?? '';

      final activeToken = (authProvider.fToken?.trim().isNotEmpty ?? false)
          ? authProvider.fToken!.trim()
          : storedToken;
      final activeCid = (authProvider.cid?.trim().isNotEmpty ?? false)
          ? authProvider.cid!.trim()
          : storedCid;

      if (!authProvider.isAuthenticated &&
          (activeToken.isEmpty || activeCid.isEmpty)) {
        return false;
      }

      if (activeToken.isEmpty || activeCid.isEmpty) {
        _profileErrorMessage =
            'Authentication session credentials are missing. Please log in again.';
        notifyListeners();
        return false;
      }

      _isProfileLoading = true;
      _profileErrorMessage = null;
      notifyListeners();

      final response = await AuthApiService.fetchProfile(
        cid: activeCid,
        token: activeToken,
      );

      if (response.error || response.data == null) {
        _profileErrorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load profile details.';
        if (AuthProvider.isUnauthorizedErrorMessage(_profileErrorMessage!)) {
          await authProvider.logout();
        }
        return false;
      }

      final fetched = response.data!;
      final current = profile;

      String pickNonEmpty(String primary, String fallback) {
        final p = primary.trim();
        return p.isNotEmpty ? p : fallback.trim();
      }

      final resolvedName = pickNonEmpty(fetched.name, current.name);
      final rawMobile = fetched.mobile.isNotEmpty
          ? fetched.mobile
          : (authProvider.mobileNumber.isNotEmpty
                ? authProvider.mobileNumber
                : (storedMobile.isNotEmpty ? storedMobile : current.phone));
      final digits = AuthProvider.sanitizePhone(rawMobile);
      final normalizedMobile =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      final formattedPhone = normalizedMobile.isNotEmpty
          ? '+91 $normalizedMobile'
          : current.phone;
      final resolvedEmail = pickNonEmpty(fetched.email, current.email);
      final resolvedCity = pickNonEmpty(fetched.city, current.city);
      final resolvedDistrict = pickNonEmpty(
        fetched.district,
        current.district.isNotEmpty ? current.district : resolvedCity,
      );
      final resolvedState = pickNonEmpty(fetched.state, current.state);
      final resolvedPincode = pickNonEmpty(fetched.pincode, current.pincode);
      final resolvedArea = pickNonEmpty(fetched.location, current.area);
      final resolvedLocation = resolvedArea.isNotEmpty
          ? resolvedArea
          : (resolvedCity.isNotEmpty
                ? resolvedCity
                : (resolvedDistrict.isNotEmpty
                      ? resolvedDistrict
                      : current.location));
      final resolvedAddress = pickNonEmpty(fetched.address, current.address);
      final resolvedImageUrl = pickNonEmpty(
        fetched.resolvedImageUrl,
        current.imageUrl,
      );

      if (resolvedArea.isNotEmpty) {
        final updatedAreas = List<String>.from(_availableAreas);
        if (resolvedPincode != _lastLookedUpPincode) {
          _availableAreas = [resolvedArea];
        } else if (!updatedAreas.contains(resolvedArea)) {
          _availableAreas = [...updatedAreas, resolvedArea];
        }
      }
      if (resolvedPincode.isNotEmpty &&
          resolvedCity.isNotEmpty &&
          resolvedState.isNotEmpty) {
        _lastLookedUpPincode = resolvedPincode;
        _pincodeLookupSucceeded = true;
      }

      UserProfileService.updateProfile(
        name: resolvedName,
        phone: formattedPhone,
        location: resolvedLocation,
        email: resolvedEmail.isNotEmpty ? resolvedEmail : null,
        pincode: resolvedPincode,
        city: resolvedCity,
        district: resolvedDistrict,
        state: resolvedState,
        area: resolvedArea,
        address: resolvedAddress,
        imageUrl: resolvedImageUrl,
        profilePercent: fetched.profilePercent,
        profileDone: fetched.profileDone,
        avatarFilePath: current.avatarFilePath,
      );

      await AuthStorageService.saveProfileDetails(
        name: resolvedName,
        phone: formattedPhone,
        location: resolvedLocation,
        email: resolvedEmail.isNotEmpty ? resolvedEmail : null,
        avatarFilePath: resolvedImageUrl.isNotEmpty
            ? resolvedImageUrl
            : current.avatarFilePath,
      );
      await authProvider.applyProfileSaveData(fetched);
      return true;
    } on UnauthorizedApiException catch (e) {
      _profileErrorMessage = e.message;
      await authProvider.logout();
      return false;
    } on AuthApiException catch (e) {
      _profileErrorMessage = e.message;
      return false;
    } catch (_) {
      _profileErrorMessage =
          'Unable to load profile details right now. Please try again.';
      return false;
    } finally {
      _fetchProfileInFlight = null;
      _isProfileLoading = false;
      notifyListeners();
    }
  }

  /// Inserts or updates user profile details via API `2510`.
  /// Synchronously guards against duplicate simultaneous submissions and only
  /// mutates persisted/local profile state after a successful backend response.
  Future<bool> submitProfileDetails({
    required AuthProvider authProvider,
    required String name,
    required String pincode,
    String email = '',
    String city = '',
    String state = '',
    String location = '',
    String address = '',
    String? imagePath,
  }) async {
    if (_isSavingProfile) return false;

    // Acquire saving lock synchronously before any `await`.
    _isSavingProfile = true;
    _profileSaveErrorMessage = null;
    notifyListeners();

    try {
      final storedCid = await AuthStorageService.getCid();
      final storedToken = await AuthStorageService.getToken();

      final resolvedCid = (authProvider.cid?.trim().isNotEmpty ?? false)
          ? authProvider.cid!.trim()
          : (storedCid ?? '');
      final resolvedToken = (authProvider.fToken?.trim().isNotEmpty ?? false)
          ? authProvider.fToken!.trim()
          : (storedToken ?? '');

      if (resolvedCid.isEmpty || resolvedToken.isEmpty) {
        _profileSaveErrorMessage =
            'Authentication session credentials are missing. Please log in again.';
        return false;
      }

      final response = await AuthApiService.saveProfile(
        cid: resolvedCid,
        token: resolvedToken,
        name: name,
        pincode: pincode,
        email: email,
        city: city,
        state: state,
        location: location,
        address: address,
        imagePath: imagePath,
      );

      if (response.error || response.data == null) {
        _profileSaveErrorMessage = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to save profile details. Please try again.';
        if (AuthProvider.isUnauthorizedErrorMessage(_profileSaveErrorMessage!)) {
          await authProvider.logout();
        }
        return false;
      }

      final saved = response.data!;
      final resolvedName =
          saved.name.isNotEmpty ? saved.name : name.trim();
      final rawMobile = saved.mobile.isNotEmpty
          ? saved.mobile
          : (authProvider.mobileNumber.isNotEmpty
                ? authProvider.mobileNumber
                : (await AuthStorageService.getMobile() ?? ''));
      final digits = AuthProvider.sanitizePhone(rawMobile);
      final normalizedMobile =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      final formattedPhone = normalizedMobile.isNotEmpty
          ? '+91 $normalizedMobile'
          : profile.phone;
      final resolvedEmail =
          saved.email.isNotEmpty ? saved.email : email.trim();
      final resolvedCity =
          saved.city.isNotEmpty ? saved.city : city.trim();
      final resolvedDistrict = saved.district.isNotEmpty
          ? saved.district
          : (profile.district.isNotEmpty ? profile.district : resolvedCity);
      final resolvedState =
          saved.state.isNotEmpty ? saved.state : state.trim();
      final resolvedPincode =
          saved.pincode.isNotEmpty ? saved.pincode : pincode.trim();
      final resolvedArea =
          saved.location.isNotEmpty ? saved.location : location.trim();
      final resolvedLocation = resolvedArea.isNotEmpty
          ? resolvedArea
          : (resolvedCity.isNotEmpty ? resolvedCity : resolvedDistrict);
      final resolvedAddress =
          saved.address.isNotEmpty ? saved.address : address.trim();
      final resolvedImageUrl = saved.resolvedImageUrl;

      UserProfileService.updateProfile(
        name: resolvedName,
        phone: formattedPhone,
        location: resolvedLocation,
        email: resolvedEmail.isNotEmpty ? resolvedEmail : null,
        pincode: resolvedPincode,
        city: resolvedCity,
        district: resolvedDistrict,
        state: resolvedState,
        area: resolvedArea,
        address: resolvedAddress,
        imageUrl: resolvedImageUrl,
        profilePercent: saved.profilePercent,
        profileDone: saved.profileDone,
        avatarFilePath: imagePath,
      );

      _lastLookedUpPincode = resolvedPincode;
      _pincodeLookupSucceeded = true;

      await AuthStorageService.saveProfileDetails(
        name: resolvedName,
        phone: formattedPhone,
        location: resolvedLocation,
        email: resolvedEmail.isNotEmpty ? resolvedEmail : null,
        avatarFilePath:
            (imagePath != null && imagePath.trim().isNotEmpty)
                ? imagePath
                : (resolvedImageUrl.isNotEmpty ? resolvedImageUrl : null),
      );
      await authProvider.applyProfileSaveData(saved);
      return true;
    } on UnauthorizedApiException catch (e) {
      _profileSaveErrorMessage = e.message;
      await authProvider.logout();
      return false;
    } on AuthApiException catch (e) {
      _profileSaveErrorMessage = e.message;
      return false;
    } catch (_) {
      _profileSaveErrorMessage =
          'Unable to save profile details right now. Please try again.';
      return false;
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
  }

  void updateProfile({
    required String name,
    required String phone,
    required String location,
    String? email,
    String? pincode,
    String? city,
    String? district,
    String? state,
    String? area,
    String? address,
    String? imageUrl,
    int? profilePercent,
    bool? profileDone,
    String? avatarAsset,
    String? avatarFilePath,
  }) {
    UserProfileService.updateProfile(
      name: name,
      phone: phone,
      location: location,
      email: email,
      pincode: pincode,
      city: city,
      district: district,
      state: state,
      area: area,
      address: address,
      imageUrl: imageUrl,
      profilePercent: profilePercent,
      profileDone: profileDone,
      avatarAsset: avatarAsset,
      avatarFilePath: avatarFilePath,
    );
  }

  void reset() {
    _isPincodeLoading = false;
    _pincodeErrorMessage = null;
    _availableAreas = const [];
    _lastLookedUpPincode = null;
    _pincodeLookupSucceeded = false;
    _isSavingProfile = false;
    _profileSaveErrorMessage = null;
    _isProfileLoading = false;
    _profileErrorMessage = null;
    _fetchProfileInFlight = null;
    UserProfileService.reset();
  }

  void _onExternalProfileChanged() {
    notifyListeners();
  }

  /// Clears cached profile/pincode error & loading state on logout without
  /// touching theme or unrelated application preferences.
  void resetAuthenticatedState() {
    _isPincodeLoading = false;
    _pincodeErrorMessage = null;
    _availableAreas = const [];
    _lastLookedUpPincode = null;
    _pincodeLookupSucceeded = false;
    _isSavingProfile = false;
    _profileSaveErrorMessage = null;
    _isProfileLoading = false;
    _profileErrorMessage = null;
    _fetchProfileInFlight = null;
    notifyListeners();
  }

  @override
  void dispose() {
    UserProfileService.profile.removeListener(_onExternalProfileChanged);
    super.dispose();
  }
}
