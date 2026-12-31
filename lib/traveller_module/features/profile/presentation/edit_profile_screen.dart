import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class EditProfileScreen extends StatefulWidget {
  final String? phoneNumber;
  final bool isInitialSetup;
  final bool isOwner;

  const EditProfileScreen({
    super.key,
    this.phoneNumber,
    this.isInitialSetup = false,
    this.isOwner = false,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF94A3B8);
  static const Color inputBorderColor = Color(0xFFE2E8F0);
  static const Duration _pincodeDebounceDuration = Duration(milliseconds: 300);

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _categoryController;
  late final TextEditingController _pincodeController;
  late final TextEditingController _districtCityController;
  late final TextEditingController _stateController;
  late final TextEditingController _addressController;

  String? _selectedImagePath;
  String? _selectedArea;
  Timer? _pincodeDebounce;

  bool _hasEditedName = false;
  bool _hasEditedEmail = false;
  bool _hasEditedPincode = false;
  bool _hasEditedAddress = false;
  bool _hasSelectedArea = false;

  @override
  void initState() {
    super.initState();
    final profileProvider = context.read<ProfileProvider>();
    final authProvider = context.read<AuthProvider>();
    final current = profileProvider.profile;

    final rawSessionPhone = authProvider.mobileNumber.isNotEmpty
        ? authProvider.mobileNumber
        : (widget.phoneNumber ?? current.phone);
    final digits = AuthProvider.sanitizePhone(rawSessionPhone);
    final cleanPhone =
        digits.length > 10 ? digits.substring(digits.length - 10) : digits;

    _selectedImagePath = current.avatarFilePath;

    _nameController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.name,
    );
    _emailController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.email,
    );
    _phoneController = TextEditingController(text: cleanPhone);
    _categoryController = TextEditingController(
      text: _resolveAccountCategoryLabel(authProvider),
    );
    _pincodeController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.pincode,
    );
    _districtCityController = TextEditingController(
      text: widget.isInitialSetup ? '' : profileProvider.districtCityDisplay,
    );
    _stateController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.state,
    );
    _addressController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.address,
    );

    if (widget.isInitialSetup) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProfileProvider>().clearLocationLookup();
      });
    } else {
      if (current.area.isNotEmpty) {
        _selectedArea = current.area;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProfileProvider>().fetchProfile(
              authProvider: context.read<AuthProvider>(),
            );
      });
    }
  }

  @override
  void dispose() {
    _pincodeDebounce?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _categoryController.dispose();
    _pincodeController.dispose();
    _districtCityController.dispose();
    _stateController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  String _resolveAccountCategoryLabel(AuthProvider authProvider) {
    final rawName = authProvider.selectedCategoryName?.trim() ?? '';
    if (rawName.isNotEmpty) {
      final lower = rawName.toLowerCase();
      if (lower.contains('owner') || authProvider.selectedCategoryValue == '1') {
        return 'Owner';
      }
      if (lower.contains('customer') ||
          lower.contains('traveller') ||
          lower.contains('traveler') ||
          authProvider.selectedCategoryValue == '2') {
        return 'Customer';
      }
      return rawName;
    }
    if (widget.isOwner || authProvider.selectedRole == UserRole.owner) {
      return 'Owner';
    }
    return 'Customer';
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;

      final validationError =
          await AuthApiService.validateProfileImageFile(image.path);
      if (!mounted) return;
      if (validationError != null) {
        _showErrorSnackBar(validationError);
        return;
      }

      setState(() {
        _selectedImagePath = image.path;
      });
    } catch (e) {
      debugPrint('Error picking profile image: $e');
    }
  }

  void _onPincodeChanged(String rawValue) {
    _hasEditedPincode = true;
    _pincodeDebounce?.cancel();
    final digits = rawValue.replaceAll(RegExp(r'\D'), '');
    final profileProvider = context.read<ProfileProvider>();
    final authProvider = context.read<AuthProvider>();

    if (digits.length < 6 || !RegExp(r'^[1-9]\d{5}$').hasMatch(digits)) {
      if (_selectedArea != null) {
        setState(() {
          _selectedArea = null;
        });
      }
      profileProvider.clearLocationLookup(pincode: digits);
      return;
    }

    if (digits == profileProvider.lastLookedUpPincode) {
      return;
    }

    setState(() {
      _selectedArea = null;
    });
    profileProvider.clearLocationLookup(pincode: digits);

    _pincodeDebounce = Timer(_pincodeDebounceDuration, () {
      if (!mounted) return;
      context.read<ProfileProvider>().lookupPincode(
            digits,
            cid: authProvider.cid,
          );
    });
  }

  Future<void> _onSaveProfile() async {
    final profileProvider = context.read<ProfileProvider>();
    final authProvider = context.read<AuthProvider>();
    if (profileProvider.isSavingProfile || authProvider.isCategorySaving) {
      return;
    }

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final pincode = _pincodeController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      _showErrorSnackBar('Please enter your full name');
      return;
    }

    if (name.length > 50) {
      _showErrorSnackBar('Full name cannot exceed 50 characters');
      return;
    }

    if (email.isNotEmpty) {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      if (!emailRegex.hasMatch(email)) {
        _showErrorSnackBar(
          'Please enter a valid email address (e.g. name@example.com)',
        );
        return;
      }
    }

    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pincode)) {
      _showErrorSnackBar('Please enter a valid 6-digit pincode');
      return;
    }

    if (_selectedImagePath != null && _selectedImagePath!.trim().isNotEmpty) {
      final imageError =
          await AuthApiService.validateProfileImageFile(_selectedImagePath!);
      if (!mounted) return;
      if (imageError != null) {
        _showErrorSnackBar(imageError);
        return;
      }
    }

    // Ensure pending debounced lookup completes before validating District/City & State
    _pincodeDebounce?.cancel();
    if (profileProvider.lastLookedUpPincode != pincode &&
        (profileProvider.city.isEmpty || profileProvider.state.isEmpty)) {
      await profileProvider.lookupPincode(pincode, cid: authProvider.cid);
      if (!mounted) return;
    }

    final resolvedCity = profileProvider.city.isNotEmpty
        ? profileProvider.city
        : profileProvider.district;
    final resolvedState = profileProvider.state;

    if (resolvedCity.isEmpty || _districtCityController.text.trim().isEmpty) {
      _showErrorSnackBar(
        profileProvider.pincodeErrorMessage ??
            'Please enter a valid pincode to populate District / City',
      );
      return;
    }

    if (resolvedState.isEmpty || _stateController.text.trim().isEmpty) {
      _showErrorSnackBar(
        profileProvider.pincodeErrorMessage ??
            'Please enter a valid pincode to populate State',
      );
      return;
    }

    final availableAreas = profileProvider.availableAreas;
    final resolvedArea =
        (_selectedArea != null && availableAreas.contains(_selectedArea))
            ? _selectedArea!
            : (profileProvider.area.isNotEmpty ? profileProvider.area : '');

    final formattedPhone = phone.startsWith('+91') ? phone : '+91 $phone';

    if (widget.isInitialSetup) {
      if (authProvider.selectedCategoryValue == null) {
        _showErrorSnackBar('Please select a role before continuing.');
        return;
      }

      final categorySaved = await authProvider.saveSelectedCategory(
        fallbackPhone: formattedPhone,
      );
      if (!mounted) return;
      if (!categorySaved) {
        _showErrorSnackBar(
          authProvider.categoryErrorMessage ??
              'Unable to save selected category. Please try again.',
        );
        return;
      }
    }

    final storedToken = await AuthStorageService.getToken();
    final hasSessionToken =
        (authProvider.fToken?.trim().isNotEmpty ?? false) ||
        (storedToken?.trim().isNotEmpty ?? false);

    if (hasSessionToken) {
      final profileSaved = await profileProvider.submitProfileDetails(
        authProvider: authProvider,
        name: name,
        pincode: pincode,
        email: email,
        city: resolvedCity,
        state: resolvedState,
        location: resolvedArea,
        address: address,
        imagePath: _selectedImagePath,
      );
      if (!mounted) return;
      if (!profileSaved) {
        _showErrorSnackBar(
          profileProvider.profileSaveErrorMessage ??
              'Unable to save profile details. Please try again.',
        );
        return;
      }
    } else {
      final localLocation =
          resolvedArea.isNotEmpty ? resolvedArea : resolvedCity;
      profileProvider.updateProfile(
        name: name,
        phone: formattedPhone,
        location: localLocation,
        email: email.isNotEmpty ? email : null,
        pincode: pincode,
        city: resolvedCity,
        district: profileProvider.district.isNotEmpty
            ? profileProvider.district
            : resolvedCity,
        state: resolvedState,
        area: resolvedArea,
        address: address,
        avatarFilePath: _selectedImagePath,
      );
      await AuthStorageService.saveProfileDetails(
        name: name,
        phone: formattedPhone,
        location: localLocation,
        email: email.isNotEmpty ? email : null,
        avatarFilePath: _selectedImagePath,
      );
      if (!mounted) return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Profile details saved successfully!',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );

    if (widget.isInitialSetup) {
      final bool isOwnerAccount =
          widget.isOwner || authProvider.selectedRole == UserRole.owner;
      try {
        final wishlistProvider = context.read<WishlistProvider>();
        if (isOwnerAccount) {
          wishlistProvider.clearSessionState();
        } else {
          unawaited(wishlistProvider.fetchWishlistIds(forceRefresh: true));
        }
      } catch (_) {}
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secAnim) =>
              isOwnerAccount ? const OwnerHomeScreen() : const HomeScreen(),
          transitionsBuilder: (context, anim, secAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
        (route) => false,
      );
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _navigateBackToRoleSelection() {
    final authProvider = context.read<AuthProvider>();
    final phone = (widget.phoneNumber != null &&
            widget.phoneNumber!.trim().isNotEmpty)
        ? widget.phoneNumber!.trim()
        : authProvider.formattedPhoneNumber;
    Navigator.of(context).pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, anim, secAnim) =>
            RoleSelectionScreen(phoneNumber: phone),
        transitionsBuilder: (context, anim, secAnim, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
      (route) => false,
    );
  }

  Future<void> _onMaybeLater() async {
    if (widget.isInitialSetup) {
      final authProvider = context.read<AuthProvider>();
      final profileProvider = context.read<ProfileProvider>();
      if (authProvider.isCategorySaving || profileProvider.isSavingProfile) {
        return;
      }

      if (authProvider.selectedCategoryValue == null) {
        _showErrorSnackBar('Please select a role before continuing.');
        _navigateBackToRoleSelection();
        return;
      }

      final saved = await authProvider.saveSelectedCategory(
        fallbackPhone: widget.phoneNumber,
      );
      if (!mounted) return;
      if (!saved) {
        _showErrorSnackBar(
          authProvider.categoryErrorMessage ??
              'Unable to save selected category. Please try again.',
        );
        return;
      }

      if (widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty) {
        profileProvider.setPhone(widget.phoneNumber!);
      }
      final bool isOwnerAccount =
          widget.isOwner || authProvider.selectedRole == UserRole.owner;
      try {
        final wishlistProvider = context.read<WishlistProvider>();
        if (isOwnerAccount) {
          wishlistProvider.clearSessionState();
        } else {
          unawaited(wishlistProvider.fetchWishlistIds(forceRefresh: true));
        }
      } catch (_) {}
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secAnim) =>
              isOwnerAccount ? const OwnerHomeScreen() : const HomeScreen(),
          transitionsBuilder: (context, anim, secAnim, child) {
            return FadeTransition(opacity: anim, child: child);
          },
        ),
        (route) => false,
      );
    } else {
      if (widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty) {
        context.read<ProfileProvider>().setPhone(widget.phoneNumber!);
      }
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final authProvider = context.watch<AuthProvider>();
    final profileProvider = context.watch<ProfileProvider>();
    final currentProfile = profileProvider.profile;

    if (!widget.isInitialSetup) {
      if (!_hasEditedName &&
          currentProfile.name.isNotEmpty &&
          _nameController.text != currentProfile.name) {
        _nameController.text = currentProfile.name;
      }
      if (!_hasEditedEmail &&
          currentProfile.email.isNotEmpty &&
          _emailController.text != currentProfile.email) {
        _emailController.text = currentProfile.email;
      }
      if (_phoneController.text.isEmpty) {
        final rawPhone = authProvider.mobileNumber.isNotEmpty
            ? authProvider.mobileNumber
            : currentProfile.phone;
        final digits = AuthProvider.sanitizePhone(rawPhone);
        final cleanPhone =
            digits.length > 10 ? digits.substring(digits.length - 10) : digits;
        if (cleanPhone.isNotEmpty) {
          _phoneController.text = cleanPhone;
        }
      }
      if (!_hasEditedPincode &&
          currentProfile.pincode.isNotEmpty &&
          _pincodeController.text != currentProfile.pincode) {
        _pincodeController.text = currentProfile.pincode;
      }
      if (!_hasEditedAddress &&
          currentProfile.address.isNotEmpty &&
          _addressController.text != currentProfile.address) {
        _addressController.text = currentProfile.address;
      }
      if (!_hasSelectedArea &&
          currentProfile.area.isNotEmpty &&
          profileProvider.availableAreas.contains(currentProfile.area) &&
          _selectedArea != currentProfile.area) {
        _selectedArea = currentProfile.area;
      }
    }

    final String nextCategory = _resolveAccountCategoryLabel(authProvider);
    if (_categoryController.text != nextCategory) {
      _categoryController.text = nextCategory;
    }

    final String nextDistrictCity = profileProvider.districtCityDisplay;
    if (_districtCityController.text != nextDistrictCity) {
      _districtCityController.text = nextDistrictCity;
    }

    final String nextState = profileProvider.state;
    if (_stateController.text != nextState) {
      _stateController.text = nextState;
    }

    final List<String> availableAreas = profileProvider.availableAreas;
    final String? dropdownArea =
        (_selectedArea != null && availableAreas.contains(_selectedArea))
            ? _selectedArea
            : null;

    final bool isSaving =
        profileProvider.isSavingProfile ||
        (widget.isInitialSetup && authProvider.isCategorySaving);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
    );

    return PopScope(
      canPop: !widget.isInitialSetup,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !widget.isInitialSetup) return;
        if (isSaving) return;
        _navigateBackToRoleSelection();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopAppBar(isSaving: isSaving),
              if (!widget.isInitialSetup && profileProvider.isProfileLoading)
                const LinearProgressIndicator(
                  minHeight: 2.5,
                  color: cyanBrand,
                  backgroundColor: Color(0xFFE0F7FA),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: ScreenUtil.maxContentWidth,
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: (20).w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!widget.isInitialSetup &&
                              profileProvider.profileErrorMessage != null) ...[
                            SizedBox(height: (12).h),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: (14).w,
                                vertical: (10).h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular((12).r),
                                border: Border.all(
                                  color: Colors.redAccent.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: Colors.redAccent,
                                    size: (18).sp,
                                  ),
                                  SizedBox(width: (8).w),
                                  Expanded(
                                    child: Text(
                                      profileProvider.profileErrorMessage!,
                                      style: GoogleFonts.poppins(
                                        fontSize: (12).sp,
                                        fontWeight: FontWeight.w500,
                                        color: darkTextColor,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        context.read<ProfileProvider>().fetchProfile(
                                              authProvider:
                                                  context.read<AuthProvider>(),
                                              force: true,
                                            ),
                                    child: Text(
                                      'Retry',
                                      style: GoogleFonts.poppins(
                                        fontSize: (12).sp,
                                        fontWeight: FontWeight.w600,
                                        color: cyanBrand,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          SizedBox(height: (16).h),

                          _buildAvatarSection(
                            remoteImageUrl: profileProvider.imageUrl,
                          ),

                          SizedBox(height: (24).h),

                          Text(
                            'Personal Details',
                            style: GoogleFonts.poppins(
                              fontSize: (15).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),

                          SizedBox(height: (16).h),

                          // 1. Full Name *
                          _buildFieldLabel('Full Name *'),
                          SizedBox(height: (8).h),
                          _buildInputField(
                            fieldKey: const ValueKey('profile_full_name_field'),
                            controller: _nameController,
                            hintText: 'Enter your full name',
                            keyboardType: TextInputType.name,
                            maxLength: 50,
                            onChanged: (_) => _hasEditedName = true,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(50),
                            ],
                          ),

                          SizedBox(height: (16).h),

                          // 2. Email Address (optional)
                          _buildFieldLabel('Email Address (optional)'),
                          SizedBox(height: (8).h),
                          _buildInputField(
                            fieldKey: const ValueKey('profile_email_field'),
                            controller: _emailController,
                            hintText: 'Enter your email address',
                            keyboardType: TextInputType.emailAddress,
                            onChanged: (_) => _hasEditedEmail = true,
                          ),

                          SizedBox(height: (16).h),

                          // 3. Mobile Number (read-only)
                          _buildFieldLabel('Mobile Number'),
                          SizedBox(height: (8).h),
                          _buildPhoneInputField(),

                          SizedBox(height: (16).h),

                          // 4. Account Category (read-only)
                          _buildFieldLabel('Account Category'),
                          SizedBox(height: (8).h),
                          _buildReadOnlyIconField(
                            fieldKey: const ValueKey('profile_category_field'),
                            controller: _categoryController,
                            hintText: 'Customer',
                            icon: Icons.badge_outlined,
                          ),

                          SizedBox(height: (24).h),

                          Text(
                            'Location Details',
                            style: GoogleFonts.poppins(
                              fontSize: (15).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),

                          SizedBox(height: (16).h),

                          // 5. Pincode *
                          _buildFieldLabel('Pincode *'),
                          SizedBox(height: (8).h),
                          _buildPincodeField(profileProvider),
                          if (profileProvider.pincodeErrorMessage != null) ...[
                            SizedBox(height: (6).h),
                            Text(
                              profileProvider.pincodeErrorMessage!,
                              style: GoogleFonts.poppins(
                                fontSize: (11.5).sp,
                                fontWeight: FontWeight.w500,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],

                          SizedBox(height: (16).h),

                          // 6. District / City * (read-only from Pincode API)
                          _buildFieldLabel('District / City *'),
                          SizedBox(height: (8).h),
                          _buildReadOnlyIconField(
                            fieldKey: const ValueKey(
                              'profile_district_city_field',
                            ),
                            controller: _districtCityController,
                            hintText: 'Auto-filled from pincode',
                            icon: Icons.location_city_outlined,
                          ),

                          SizedBox(height: (16).h),

                          // 7. State (read-only from Pincode API)
                          _buildFieldLabel('State'),
                          SizedBox(height: (8).h),
                          _buildReadOnlyIconField(
                            fieldKey: const ValueKey('profile_state_field'),
                            controller: _stateController,
                            hintText: 'Auto-filled from pincode',
                            icon: Icons.map_outlined,
                          ),

                          SizedBox(height: (16).h),

                          // 8. Area / Locality (dynamic dropdown)
                          _buildFieldLabel('Area / Locality'),
                          SizedBox(height: (8).h),
                          _buildAreaDropdown(
                            availableAreas: availableAreas,
                            selectedArea: dropdownArea,
                            onChanged: (value) {
                              setState(() {
                                _hasSelectedArea = true;
                                _selectedArea = value;
                              });
                              profileProvider.selectArea(value);
                            },
                          ),

                          SizedBox(height: (16).h),

                          // 9. Full Address (multiline optional)
                          _buildFieldLabel('Full Address (optional)'),
                          SizedBox(height: (8).h),
                          _buildMultilineAddressField(),

                          SizedBox(height: (32).h),

                          // Bottom "Done" Button
                          Center(
                            child: SizedBox(
                              width: (240).w,
                              height: (48).h,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: cyanBrand,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular((24).r),
                                  ),
                                  elevation: 0,
                                ),
                                onPressed: isSaving ? null : _onSaveProfile,
                                child: isSaving
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                Colors.white,
                                              ),
                                        ),
                                      )
                                    : Text(
                                        'Done',
                                        style: GoogleFonts.poppins(
                                          fontSize: (16).sp,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                              ),
                            ),
                          ),

                          if (widget.isInitialSetup) ...[
                            SizedBox(height: (12).h),
                            Center(
                              child: SizedBox(
                                width: (240).w,
                                height: (48).h,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(
                                      color: Color(0xFFCBD5E1),
                                      width: 1.2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        (24).r,
                                      ),
                                    ),
                                    elevation: 0,
                                  ),
                                  onPressed: isSaving ? null : _onMaybeLater,
                                  child: Text(
                                    'Maybe Later',
                                    style: GoogleFonts.poppins(
                                      fontSize: (15).sp,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF64748B),
                                      letterSpacing: 0.1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          SizedBox(height: (24).h),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopAppBar({required bool isSaving}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (18).w, vertical: (12).h),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (widget.isInitialSetup) {
                if (isSaving) return;
                _navigateBackToRoleSelection();
              } else {
                Navigator.of(context).maybePop();
              }
            },
            child: Padding(
              padding: EdgeInsets.all((4).w),
              child: Icon(
                Icons.arrow_back,
                color: Theme.of(context).colorScheme.onSurface,
                size: (22).sp,
              ),
            ),
          ),
          SizedBox(width: (12).w),
          Text(
            widget.isOwner ? 'Owner Profile' : 'Edit Profile',
            style: GoogleFonts.poppins(
              fontSize: (17.5).sp,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarImage(String remoteImageUrl) {
    final defaultAvatar = Image.asset(
      'Assets/traveller_module/profile_assets/example_image_5.png',
      width: (88).w,
      height: (88).w,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
      errorBuilder: (_, error, stackTrace) => Container(
        width: (88).w,
        height: (88).w,
        color: const Color(0xFFF1F5F9),
        child: Icon(
          Icons.person_rounded,
          size: (44).sp,
          color: cyanBrand,
        ),
      ),
    );

    if (_selectedImagePath != null &&
        _selectedImagePath!.trim().isNotEmpty &&
        File(_selectedImagePath!).existsSync()) {
      return Image.file(
        File(_selectedImagePath!),
        width: (88).w,
        height: (88).w,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, error, stackTrace) => defaultAvatar,
      );
    }

    if (remoteImageUrl.trim().isNotEmpty) {
      return Image.network(
        remoteImageUrl.trim(),
        width: (88).w,
        height: (88).w,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, error, stackTrace) => defaultAvatar,
      );
    }

    return defaultAvatar;
  }

  Widget _buildAvatarSection({required String remoteImageUrl}) {
    return SizedBox(
      width: double.infinity,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _pickImageFromGallery,
              child: SizedBox(
                width: (88).w,
                height: (88).w,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipOval(child: _buildAvatarImage(remoteImageUrl)),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Image.asset(
                        'Assets/loginscreen_Assets/profile_add_icon_1.png',
                        width: (28).w,
                        height: (28).w,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stackTrace) => Container(
                          width: (28).w,
                          height: (28).w,
                          decoration: BoxDecoration(
                            color: const Color(0xFF5CDAE8),
                            borderRadius: BorderRadius.circular((8).r),
                            border: Border.all(color: Colors.white, width: 2.0),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: (18).sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: (10).h),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _pickImageFromGallery,
              child: Text(
                'Add Photo',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w500,
                  color: darkTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  InputDecoration _borderlessInputDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        color: subTextColor,
        fontWeight: FontWeight.w400,
      ),
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      isDense: true,
      counterText: '',
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildInputField({
    Key? fieldKey,
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    int? maxLength,
  }) {
    return Container(
      height: (48).h,
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: Center(
        child: TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          maxLength: maxLength,
          style: GoogleFonts.poppins(
            fontSize: (13).sp,
            fontWeight: FontWeight.w500,
            color: darkTextColor,
          ),
          decoration: _borderlessInputDecoration(hintText: hintText),
        ),
      ),
    );
  }

  Widget _buildPhoneInputField() {
    return Container(
      height: (48).h,
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '+91',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                ),
              ),
              SizedBox(width: (4).w),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: const Color(0xFF94A3B8),
                size: (18).sp,
              ),
            ],
          ),
          SizedBox(width: (10).w),
          Container(height: (20).h, width: 1.0, color: const Color(0xFFE2E8F0)),
          SizedBox(width: (10).w),
          Expanded(
            child: TextField(
              key: const ValueKey('profile_mobile_field'),
              controller: _phoneController,
              readOnly: true,
              enableInteractiveSelection: false,
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
              decoration: _borderlessInputDecoration(
                hintText: '10-digit mobile number',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyIconField({
    required Key fieldKey,
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
  }) {
    return Container(
      height: (48).h,
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(icon, color: cyanBrand, size: (18).sp),
          SizedBox(width: (8).w),
          Expanded(
            child: TextField(
              key: fieldKey,
              controller: controller,
              readOnly: true,
              enableInteractiveSelection: false,
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
              decoration: _borderlessInputDecoration(hintText: hintText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPincodeField(ProfileProvider profileProvider) {
    return Container(
      height: (48).h,
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.pin_drop_outlined, color: cyanBrand, size: (18).sp),
          SizedBox(width: (8).w),
          Expanded(
            child: TextField(
              key: const ValueKey('profile_pincode_field'),
              controller: _pincodeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: _onPincodeChanged,
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                fontWeight: FontWeight.w500,
                color: darkTextColor,
              ),
              decoration: _borderlessInputDecoration(
                hintText: 'Enter 6-digit pincode',
              ),
            ),
          ),
          if (profileProvider.isPincodeLoading)
            SizedBox(
              width: (18).w,
              height: (18).w,
              child: const CircularProgressIndicator(
                strokeWidth: 2.0,
                color: cyanBrand,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAreaDropdown({
    required List<String> availableAreas,
    required String? selectedArea,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: (48).h,
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: cyanBrand, size: (18).sp),
          SizedBox(width: (8).w),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: const ValueKey('profile_area_dropdown'),
                value: selectedArea,
                isExpanded: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: const Color(0xFF94A3B8),
                  size: (20).sp,
                ),
                hint: Text(
                  availableAreas.isEmpty
                      ? 'Enter pincode to load areas'
                      : 'Select area / locality',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: subTextColor,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w500,
                  color: darkTextColor,
                ),
                items: availableAreas
                    .map(
                      (area) => DropdownMenuItem<String>(
                        value: area,
                        child: Text(
                          area,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (13).sp,
                            fontWeight: FontWeight.w500,
                            color: darkTextColor,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: availableAreas.isEmpty ? null : onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultilineAddressField() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: inputBorderColor, width: 1.2),
      ),
      child: TextField(
        key: const ValueKey('profile_address_field'),
        controller: _addressController,
        keyboardType: TextInputType.streetAddress,
        onChanged: (_) => _hasEditedAddress = true,
        minLines: 3,
        maxLines: 4,
        style: GoogleFonts.poppins(
          fontSize: (13).sp,
          fontWeight: FontWeight.w500,
          color: darkTextColor,
        ),
        decoration: _borderlessInputDecoration(
          hintText: 'Enter full address (optional)',
        ),
      ),
    );
  }
}
