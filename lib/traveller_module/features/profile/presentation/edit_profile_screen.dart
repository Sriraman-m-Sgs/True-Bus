import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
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

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _locationController;
  late final TextEditingController _emailController;
  String? _selectedImagePath;

  @override
  void initState() {
    super.initState();
    final current = context.read<ProfileProvider>().profile;
    final initialPhone = widget.phoneNumber ?? current.phone;

    // Clean initial phone to digits or keep formatted
    String cleanPhone = initialPhone.replaceAll('+91', '').trim();

    _selectedImagePath = current.avatarFilePath;

    _nameController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.name,
    );
    _phoneController = TextEditingController(text: cleanPhone);
    _locationController = TextEditingController(
      text: widget.isInitialSetup ? '' : current.location,
    );
    _emailController = TextEditingController(
      text: widget.isInitialSetup ? '' : (current.email),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImagePath = image.path;
        });
      }
    } catch (e) {
      debugPrint('Error picking profile image: $e');
    }
  }

  Future<void> _onSaveProfile() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final location = _locationController.text.trim();
    final email = _emailController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter your full name',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final nameWords = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (nameWords.length > 25) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Full name cannot exceed 25 words',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter your location',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (email.isNotEmpty) {
      final emailRegex = RegExp(
        r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
      );
      if (!emailRegex.hasMatch(email)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter a valid email address (e.g. name@example.com)',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final formattedPhone = phone.startsWith('+91') ? phone : '+91 $phone';

    if (widget.isInitialSetup) {
      final authProvider = context.read<AuthProvider>();
      if (authProvider.isCategorySaving) return;

      final digits = AuthProvider.sanitizePhone(formattedPhone);
      final normalizedFallback =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      final effectiveMobile = authProvider.mobileNumber.isNotEmpty
          ? authProvider.mobileNumber
          : normalizedFallback;

      if (!AuthProvider.isDeveloperBypassNumber(effectiveMobile) &&
          authProvider.selectedCategoryValue == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please select a role before continuing.',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final saved = await authProvider.saveSelectedCategory(
        fallbackPhone: formattedPhone,
      );
      if (!mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.categoryErrorMessage ??
                  'Unable to save selected category. Please try again.',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    context.read<ProfileProvider>().updateProfile(
      name: name,
      phone: formattedPhone,
      location: location,
      email: email.isNotEmpty ? email : null,
      avatarFilePath: _selectedImagePath,
    );
    await AuthStorageService.saveProfileDetails(
      name: name,
      phone: formattedPhone,
      location: location,
      email: email.isNotEmpty ? email : null,
      avatarFilePath: _selectedImagePath,
    );
    if (!mounted) return;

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
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secAnim) =>
              widget.isOwner ? const OwnerHomeScreen() : const HomeScreen(),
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
      if (authProvider.isCategorySaving) return;

      final digits = AuthProvider.sanitizePhone(widget.phoneNumber ?? '');
      final normalizedFallback =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
      final effectiveMobile = authProvider.mobileNumber.isNotEmpty
          ? authProvider.mobileNumber
          : normalizedFallback;

      if (!AuthProvider.isDeveloperBypassNumber(effectiveMobile) &&
          authProvider.selectedCategoryValue == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please select a role before continuing.',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _navigateBackToRoleSelection();
        return;
      }

      final saved = await authProvider.saveSelectedCategory(
        fallbackPhone: widget.phoneNumber,
      );
      if (!mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.categoryErrorMessage ??
                  'Unable to save selected category. Please try again.',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      if (widget.phoneNumber != null && widget.phoneNumber!.trim().isNotEmpty) {
        context.read<ProfileProvider>().setPhone(widget.phoneNumber!);
      }
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, anim, secAnim) =>
              widget.isOwner ? const OwnerHomeScreen() : const HomeScreen(),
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
        if (context.read<AuthProvider>().isCategorySaving) return;
        _navigateBackToRoleSelection();
      },
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar matching Figma [ ← ] Edit Profile
            _buildTopAppBar(),

            // Scrollable Content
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
                    SizedBox(height: (16).h),

                    // Avatar with (+) badge & "Add Photo"
                    _buildAvatarSection(),

                    SizedBox(height: (28).h),

                    // "Personal Information" Header
                    Text(
                      'Personal Information',
                      style: GoogleFonts.poppins(
                        fontSize: (15).sp,
                        fontWeight: FontWeight.w700,
                        color: darkTextColor,
                      ),
                    ),

                    SizedBox(height: (18).h),

                    // 1. Full name
                    _buildFieldLabel('Full name'),
                    SizedBox(height: (8).h),
                    _buildInputField(
                      controller: _nameController,
                      hintText: 'Enter your name',
                      keyboardType: TextInputType.name,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z\s]'),
                        ),
                        TextInputFormatter.withFunction((oldValue, newValue) {
                          final words = newValue.text
                              .trim()
                              .split(RegExp(r'\s+'))
                              .where((w) => w.isNotEmpty)
                              .toList();
                          if (words.length > 25) {
                            return oldValue;
                          }
                          return newValue;
                        }),
                      ],
                    ),

                    SizedBox(height: (16).h),

                    // 2. Mobile number
                    _buildFieldLabel('Mobile number'),
                    SizedBox(height: (8).h),
                    _buildPhoneInputField(),

                    SizedBox(height: (16).h),

                    // 3. Location
                    _buildFieldLabel('Location'),
                    SizedBox(height: (8).h),
                    _buildLocationInputField(),

                    SizedBox(height: (16).h),

                    // 4. Email address (optional)
                    _buildFieldLabel('Email address (optional)'),
                    SizedBox(height: (8).h),
                    _buildInputField(
                      controller: _emailController,
                      hintText: 'Enter your email address',
                      keyboardType: TextInputType.emailAddress,
                    ),

                    SizedBox(height: (36).h),

                    // Bottom "Done" Button matching screenshot
                    Center(
                      child: SizedBox(
                        width: (240).w,
                        height: (48).h,
                        child: Builder(
                          builder: (context) {
                            final isSaving =
                                widget.isInitialSetup &&
                                context.select<AuthProvider, bool>(
                                  (auth) => auth.isCategorySaving,
                                );
                            return ElevatedButton(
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
                            );
                          },
                        ),
                      ),
                    ),

                    if (widget.isInitialSetup) ...[
                      SizedBox(height: (12).h),

                      // "Maybe Later" Button
                      Center(
                        child: SizedBox(
                          width: (240).w,
                          height: (48).h,
                          child: Builder(
                            builder: (context) {
                              final isSaving = context.select<AuthProvider, bool>(
                                (auth) => auth.isCategorySaving,
                              );
                              return OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Color(0xFFCBD5E1),
                                    width: 1.2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular((24).r),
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
                              );
                            },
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

  Widget _buildTopAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (18).w, vertical: (12).h),
      child: Row(
        children: [
          // Back button without border
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (widget.isInitialSetup) {
                if (context.read<AuthProvider>().isCategorySaving) return;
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

  Widget _buildAvatarSection() {
    return SizedBox(
      width: double.infinity,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Avatar + Plus Badge (Clicking triggers gallery image picker)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _pickImageFromGallery,
              child: SizedBox(
                width: (88).w,
                height: (88).w,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Avatar circular image (Gallery selected or default asset)
                    ClipOval(
                      child:
                          (_selectedImagePath != null &&
                              File(_selectedImagePath!).existsSync())
                          ? Image.file(
                              File(_selectedImagePath!),
                              width: (88).w,
                              height: (88).w,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, error, stackTrace) =>
                                  Image.asset(
                                    'Assets/traveller_module/profile_assets/example_image_5.png',
                                    width: (88).w,
                                    height: (88).w,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                  ),
                            )
                          : Image.asset(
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
                            ),
                    ),

                    // Plus Badge at bottom-right corner (Assets/loginscreen_Assets/profile_add_icon_1.png)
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
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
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
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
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

  Widget _buildLocationInputField() {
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
            child: TextField(
              controller: _locationController,
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                fontWeight: FontWeight.w500,
                color: darkTextColor,
              ),
              decoration: _borderlessInputDecoration(
                hintText: 'Enter your location',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
