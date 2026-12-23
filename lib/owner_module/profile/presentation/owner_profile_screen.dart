import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Screen for Owner Profile Tab matching Figma "Profile Screen" reference design
class OwnerProfileScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final bool showBottomNav;
  final ValueChanged<int>? onTabTap;
  final VoidCallback? onAddTap;

  const OwnerProfileScreen({
    super.key,
    this.onBack,
    this.showBottomNav = false,
    this.onTabTap,
    this.onAddTap,
  });

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);

  void _showEditProfileDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const EditProfileScreen(isInitialSetup: false),
      ),
    );
  }



  void _showFaqDialog() {
    final isDark = context.read<ThemeProvider>().isDark;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.75,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: EdgeInsets.all((20).w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: (40).w,
                      height: (4).h,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF475569)
                            : const Color(0xFFDDDDDD),
                        borderRadius: BorderRadius.circular((2).r),
                      ),
                    ),
                  ),
                  SizedBox(height: (14).h),
                  Text(
                    'Help Centre & Support FAQ',
                    style: GoogleFonts.poppins(
                      fontSize: (18).sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : darkTextColor,
                    ),
                  ),
                  SizedBox(height: (8).h),
                  Divider(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                  _buildFaqItem(
                    'How do I list a new vehicle?',
                    'Tap the center (+) button in the bottom navigation bar to open the List Vehicles flow. Complete vehicle specs, amenities, service areas, and RC documents.',
                    isDark,
                  ),
                  _buildFaqItem(
                    'How are bookings managed?',
                    'When travellers request a vehicle, booking requests appear in the Bookings tab. You can review route, date, and passenger details directly.',
                    isDark,
                  ),
                  _buildFaqItem(
                    'What do the Listing Plans include?',
                    'Listing plans (Starter Plan, Growing Fleet, Operator Plus) preview fleet visibility tiers and priority support tools. Official pricing and limits await company confirmation.',
                    isDark,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFaqItem(String q, String a, bool isDark) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: (8).h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            q,
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : darkTextColor,
            ),
          ),
          SizedBox(height: (4).h),
          Text(
            a,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: isDark ? const Color(0xFF94A3B8) : subTextColor,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  void _showDisclaimerDialog(String title, String content) {
    final isDark = context.read<ThemeProvider>().isDark;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((18).r),
          ),
          title: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: (16).sp,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : darkTextColor,
            ),
          ),
          content: Text(
            content,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: isDark ? const Color(0xFF94A3B8) : subTextColor,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Understood',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: cyanBrand,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showThemeDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            final isDark = themeProvider.isDark;
            final bg = isDark ? const Color(0xFF1E293B) : Colors.white;
            final textCol = isDark ? Colors.white : darkTextColor;

            return Container(
              padding: EdgeInsets.symmetric(
                horizontal: (20).w,
                vertical: (18).h,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((24).r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: (16).r,
                    offset: Offset(0, (-4).h),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: (40).w,
                      height: (4).h,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF475569)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular((2).r),
                      ),
                    ),
                    SizedBox(height: (16).h),
                    Text(
                      'Choose Theme',
                      style: GoogleFonts.poppins(
                        fontSize: (17).sp,
                        fontWeight: FontWeight.w700,
                        color: textCol,
                      ),
                    ),
                    SizedBox(height: (18).h),
                    _buildThemeOptionTile(
                      icon: Icons.wb_sunny_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      iconAsset: 'Assets/traveller_module/profile_assets/theme_icon_1.png',
                      title: 'Light Mode',
                      subtitle: 'Clean, bright and crisp appearance',
                      isSelected: !isDark,
                      isDark: isDark,
                      onTap: () {
                        themeProvider.setThemeMode(ThemeMode.light);
                        Navigator.pop(sheetCtx);
                      },
                    ),
                    SizedBox(height: (12).h),
                    _buildThemeOptionTile(
                      icon: Icons.nightlight_round,
                      iconColor: cyanBrand,
                      iconAsset: null,
                      title: 'Dark Mode',
                      subtitle: 'Gentle on your eyes in low light',
                      isSelected: isDark,
                      isDark: isDark,
                      onTap: () {
                        themeProvider.setThemeMode(ThemeMode.dark);
                        Navigator.pop(sheetCtx);
                      },
                    ),
                    SizedBox(height: (10).h),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildThemeOptionTile({
    required IconData icon,
    required Color iconColor,
    String? iconAsset,
    required String title,
    required String subtitle,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final borderColor = isSelected
        ? cyanBrand
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));
    final tileBg = isSelected
        ? (isDark ? const Color(0xFF0F3B46) : const Color(0xFFF0FBFC))
        : (isDark ? const Color(0xFF0F172A) : Colors.white);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: tileBg,
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: borderColor, width: isSelected ? 1.8 : 1.0),
        ),
        child: Row(
          children: [
            Container(
              width: (40).w,
              height: (40).w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? iconColor.withValues(alpha: 0.15)
                    : (isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9)),
              ),
              child: Center(
                child: iconAsset != null
                    ? Image.asset(
                        iconAsset,
                        width: (20).w,
                        height: (20).w,
                        fit: BoxFit.contain,
                        color: iconColor,
                        errorBuilder: (_, error, stackTrace) =>
                            Icon(icon, size: (20).sp, color: iconColor),
                      )
                    : Icon(icon, size: (20).sp, color: iconColor),
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: (14).sp,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isDark ? Colors.white : darkTextColor,
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? const Color(0xFF94A3B8) : subTextColor,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: cyanBrand, size: (22).sp),
          ],
        ),
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xFF333333).withValues(alpha: 0.72),
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.white,
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (16).h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((24).r),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 380.0,
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB((20).w, (24).h, (20).w, (20).h),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'Assets/traveller_module/profile_assets/logout_icon_2.png',
                  width: (170).w,
                  height: (125).h,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stackTrace) => Container(
                    width: (90).w,
                    height: (90).w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFFECEC),
                    ),
                    child: Icon(
                      Icons.logout_rounded,
                      size: (44).sp,
                      color: const Color(0xFFE53935),
                    ),
                  ),
                ),
                SizedBox(height: (16).h),
                Text(
                  'Log Out?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (19).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (8).h),
                Text(
                  'Are you sure you want to log out\nof your account?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w400,
                    color: subTextColor,
                    height: 1.45,
                  ),
                ),
                SizedBox(height: (24).h),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(dialogCtx),
                        child: Container(
                          height: (44).h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular((22).r),
                            border: Border.all(color: cyanBrand, width: 1.5),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: cyanBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: (12).w),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () async {
                          final authProvider = context.read<AuthProvider>();
                          final rootNavigator = Navigator.of(context);
                          final dialogNavigator = Navigator.of(dialogCtx);
                          await authProvider.logout();
                          if (dialogCtx.mounted) {
                            dialogNavigator.pop();
                          }
                          if (!mounted) return;
                          rootNavigator.pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        },
                        child: Container(
                          height: (44).h,
                          decoration: BoxDecoration(
                            color: cyanBrand,
                            borderRadius: BorderRadius.circular((22).r),
                            boxShadow: [
                              BoxShadow(
                                color: cyanBrand.withValues(alpha: 0.35),
                                blurRadius: (8).r,
                                offset: Offset(0, (2).h),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                color: Colors.white,
                                size: (17).sp,
                              ),
                              SizedBox(width: (6).w),
                              Flexible(
                                child: Text(
                                  'Logout',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: (13.5).sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final userProfile = context.watch<ProfileProvider>().profile;

    final Widget content = Column(
      children: [
        // 1. Top Bar: Back Arrow + "Profile"
        _buildTopBar(),

        // 2. Scrollable Body
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: (16).w,
              vertical: (10).h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Profile Header Card
                _buildProfileHeaderCard(userProfile),

                SizedBox(height: (16).h),

                // 2. Personal Information Card
                _buildPersonalInformationCard(userProfile),

                SizedBox(height: (16).h),

                // 3. Subscription Card (Cyan outer container with Pro Plan card)
                _buildSubscriptionCard(),

                SizedBox(height: (16).h),

                // 4. Support & Settings Section
                _buildSupportAndSettingsSection(),

                SizedBox(height: (16).h),

                // 5. Logout Card
                _buildLogoutCard(),

                // Bottom clearance for bottom navigation bar
                SizedBox(height: (100).h),
              ],
            ),
          ),
        ),
      ],
    );

    if (widget.showBottomNav) {
      return Scaffold(
        backgroundColor: Colors.white,
        extendBody: true,
        body: SafeArea(bottom: false, child: content),
        bottomNavigationBar: OwnerBottomNavigationBar(
          currentIndex: 3,
          onTap: (index) {
            if (index == 0) {
              if (widget.onBack != null) {
                widget.onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            } else if (widget.onTabTap != null) {
              widget.onTabTap!(index);
            }
          },
          onAddTap: widget.onAddTap ?? () {},
        ),
      );
    }

    return SafeArea(bottom: false, child: content);
  }

  /// Top Bar with back arrow and "Profile" title
  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (4).w, vertical: (4).h),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: darkTextColor,
              size: (22).sp,
            ),
            onPressed: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            },
          ),
          SizedBox(width: (4).w),
          Text(
            'Profile',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Profile Header Card matching Figma
  Widget _buildProfileHeaderCard(UserProfile userProfile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: (20).h, horizontal: (16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (10).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        children: [
          // Circular Avatar (Sanjay Avatar)
          ClipOval(
            child:
                (userProfile.avatarFilePath != null &&
                    File(userProfile.avatarFilePath!).existsSync())
                ? Image.file(
                    File(userProfile.avatarFilePath!),
                    width: (76).w,
                    height: (76).w,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, error, stackTrace) => Image.asset(
                      userProfile.avatarAsset,
                      width: (76).w,
                      height: (76).w,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  )
                : Image.asset(
                    userProfile.avatarAsset,
                    width: (76).w,
                    height: (76).w,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, error, stackTrace) => Container(
                      width: (76).w,
                      height: (76).w,
                      color: const Color(0xFFE2E8F0),
                      child: Icon(
                        Icons.person_rounded,
                        size: 40.sp,
                        color: cyanBrand,
                      ),
                    ),
                  ),
          ),
          SizedBox(height: (12).h),

          // Welcome, Sanjay !
          Text(
            userProfile.name.trim().isNotEmpty
                ? 'Welcome, ${userProfile.name.trim().split(RegExp(r'\s+')).first} !'
                : 'Welcome, Sanjay !',
            style: GoogleFonts.poppins(
              fontSize: (17).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (6).h),

          // "Vehicle Owner" Pill Badge
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (14).w,
              vertical: (3.5).h,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F7FA),
              borderRadius: BorderRadius.circular((14).r),
            ),
            child: Text(
              'Vehicle Owner',
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w600,
                color: cyanBrand,
              ),
            ),
          ),
          SizedBox(height: (12).h),

          // "Edit Profile" Pill Button
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _showEditProfileDialog,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (18).w,
                vertical: (6.5).h,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F5F7),
                borderRadius: BorderRadius.circular((20).r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: (4).r,
                    offset: Offset(0, (1).h),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: (20).w,
                    height: (20).w,
                    decoration: BoxDecoration(
                      color: Color(0xFFFFFFFF),
                       shape: BoxShape.circle,
                       border: Border.all(color: Colors.grey) ,                
                    ),
                    padding: EdgeInsets.all((3.5).w),
                    child: Center(
                      child: Image.asset(
                        'Assets/traveller_module/profile_assets/edit_icon_3.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stackTrace) => Icon(
                          Icons.edit_rounded,
                          size: 11.sp,
                          color: cyanBrand,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: (6).w),
                  Text(
                    'Edit Profile',
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: FontWeight.w600,
                      color: cyanBrand,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 2. Personal Information Card
  Widget _buildPersonalInformationCard(UserProfile userProfile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (10).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Personal Information',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (16).h),

          // Full Name
          _buildInfoRow(
            iconAsset:
                'Assets/traveller_module/profile_assets/person_icon_2.png',
            fallbackIcon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: userProfile.name.isNotEmpty
                ? userProfile.name
                : 'Sanjay Kumar',
          ),
          SizedBox(height: (14).h),

          // Mobile Number
          _buildInfoRow(
            iconAsset:
                'Assets/traveller_module/profile_assets/phone_icon_4.png',
            fallbackIcon: Icons.phone_outlined,
            label: 'Mobile Number',
            value: userProfile.phone.isNotEmpty
                ? userProfile.phone
                : '+91 9355648790',
          ),
          SizedBox(height: (14).h),

          // Email Address
          _buildInfoRow(
            iconAsset: 'Assets/traveller_module/profile_assets/mail_icon_2.png',
            fallbackIcon: Icons.mail_outline_rounded,
            label: 'Email Address',
            value: userProfile.email.isNotEmpty
                ? userProfile.email
                : 'sanjay@travel.com',
          ),
          SizedBox(height: (14).h),

          // Location
          _buildInfoRow(
            iconAsset:
                'Assets/traveller_module/profile_assets/location_icon_3.png',
            fallbackIcon: Icons.location_on_outlined,
            label: 'Location',
            value: userProfile.location.isNotEmpty
                ? userProfile.location
                : 'Coimbatore',
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required String iconAsset,
    required IconData fallbackIcon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: (34).w,
          height: (34).w,
          decoration: BoxDecoration(
            color: const Color(0xFFF0FBFC),
            borderRadius: BorderRadius.circular((8).r),
          ),
          child: Center(
            child: Image.asset(
              iconAsset,
              width: (16).w,
              height: (16).w,
              fit: BoxFit.contain,
              color: cyanBrand,
              errorBuilder: (_, error, stackTrace) =>
                  Icon(fallbackIcon, size: 16.sp, color: cyanBrand),
            ),
          ),
        ),
        SizedBox(width: (12).w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  fontWeight: FontWeight.w400,
                  color: subTextColor,
                ),
              ),
              SizedBox(height: (1).h),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 3. Subscription Card matching Figma (Cyan Card with Pro Plan + Features + Manage Subscription)
  Widget _buildSubscriptionCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const OwnerSubscriptionScreen(),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: cyanBrand,
        borderRadius: BorderRadius.circular((18).r),
        boxShadow: [
          BoxShadow(
            color: cyanBrand.withValues(alpha: 0.25),
            blurRadius: (10).r,
            offset: Offset(0, (4).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Yellow star/medal icon (subscription_icon_1.png) + "Subscription"
          Row(
            children: [
              Image.asset(
                'Assets/owner_module/owner_homescreen_assets/subscription_icon_1.png',
                width: (25).w,
                height: (25).h,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.stars_rounded,
                  color: const Color(0xFFF59E0B),
                  size: (20).sp,
                ),
              ),
              SizedBox(width: (10).w),
              Text(
                'Subscription',
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),

          // Inner White Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all((14).w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular((14).r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: "Pro Plan" + ACTIVE badge | Crown & badge illustration (subdcription_icon_2.png)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: (10).h),
                          Row(
                            children: [
                              Flexible(
                                child: Builder(
                                  builder: (context) {
                                    String planTitle = 'Growing Fleet';
                                    try {
                                      planTitle = context
                                          .watch<OwnerSubscriptionProvider>()
                                          .currentPlan;
                                    } on ProviderNotFoundException {
                                      planTitle = 'Growing Fleet';
                                    }
                                    return Text(
                                      planTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: (14).sp,
                                        fontWeight: FontWeight.w700,
                                        color: darkTextColor,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: (5).w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: (8).w,
                                  vertical: (2).h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular((10).r),
                                ),
                                child: Text(
                                  'ACTIVE',
                                  style: GoogleFonts.poppins(
                                    fontSize: (9.5).sp,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF16A34A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: (7).h),
                          Text(
                            'Valid till: 31 Dec 2026',
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w400,
                              color: subTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Crown Graphic on Right (subdcription_icon_2.png)
                    SizedBox(width: (8).w),
                    Image.asset(
                      'Assets/owner_module/owner_homescreen_assets/subscription_icon_2.png',
                      width: (100).w,
                      height: (60).h,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.workspace_premium_rounded,
                        color: const Color(0xFFF59E0B),
                        size: (32).sp,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: (8).h),

                // 3 Features with check icons
                _buildSubscriptionFeature('Unlimited Vehicle Listings'),
                SizedBox(height: (6).h),
                _buildSubscriptionFeature('Priority Support'),
                SizedBox(height: (6).h),
                _buildSubscriptionFeature('Advanced Booking Management'),

                SizedBox(height: (14).h),

                // "Manage Subscription" White Pill Button with Cyan Border
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const OwnerSubscriptionScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    height: (36).h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((18).r),
                      border: Border.all(color: cyanBrand, width: 1.2),
                    ),
                    child: Center(
                      child: Text(
                        'Manage Subscription',
                        style: GoogleFonts.poppins(
                          fontSize: (12).sp,
                          fontWeight: FontWeight.w600,
                          color: cyanBrand,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildSubscriptionFeature(String text) {
    return Row(
      children: [
        Icon(Icons.check_circle_rounded, color: cyanBrand, size: (15).sp),
        SizedBox(width: (8).w),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w500,
              color: darkTextColor,
            ),
          ),
        ),
      ],
    );
  }

  /// 4. Support & Settings Section Card
  Widget _buildSupportAndSettingsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Support & Settings',
          style: GoogleFonts.poppins(
            fontSize: (14).sp,
            fontWeight: FontWeight.w700,
            color: darkTextColor,
          ),
        ),
        SizedBox(height: (12).h),
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (8).h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((18).r),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: (10).r,
                offset: Offset(0, (2).h),
              ),
            ],
          ),
          child: Column(
            children: [
              // 1. Notifications
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/notification_icon_1.png',
                fallbackIcon: Icons.notifications_none_rounded,
                title: 'Notifications',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notifications are up to date.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              _buildDivider(),

              // 2. Theme
              _buildSettingItem(
                iconAsset:
                    'Assets/traveller_module/profile_assets/theme_icon_1.png',
                fallbackIcon: Icons.wb_sunny_outlined,
                title: 'Theme',
                onTap: _showThemeDialog,
              ),
              _buildDivider(),

              // 3. Help & Support
              _buildSettingItem(
                iconAsset:
                    'Assets/traveller_module/profile_assets/contact_icon_1.png',
                fallbackIcon: Icons.headset_mic_outlined,
                title: 'Help & Support',
                onTap: _showFaqDialog,
              ),
              _buildDivider(),

              // 4. About True Travel
              _buildSettingItem(
                iconAsset:
                    'Assets/traveller_module/profile_assets/issue_icon_3.png',
                fallbackIcon: Icons.info_outline_rounded,
                title: 'About True Travel',
                onTap: () {
                  _showDisclaimerDialog(
                    'About True Travel',
                    'True Travel is a premier Tamil Nadu vehicle discovery and booking enquiry platform connecting travelers with verified bus and tempo operators.',
                  );
                },
              ),
              _buildDivider(),

              // 5. Privacy Policy
              _buildSettingItem(
                iconAsset:
                    'Assets/traveller_module/profile_assets/safety_icon_2.png',
                fallbackIcon: Icons.shield_outlined,
                title: 'Privacy Policy',
                onTap: () {
                  _showDisclaimerDialog(
                    'Privacy Policy',
                    'Your personal data is encrypted and securely stored. We never sell your personal information or contact details to third parties.',
                  );
                },
              ),
              _buildDivider(),

              // 6. Terms & Conditions
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/document_icon_2.png',
                fallbackIcon: Icons.description_outlined,
                title: 'Terms & Conditions',
                onTap: () {
                  _showDisclaimerDialog(
                    'Terms & Conditions',
                    'True Travel is an independent discovery platform connecting vehicle owners and travellers across Tamil Nadu. Rates and availability are indicative.',
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingItem({
    required String iconAsset,
    required IconData fallbackIcon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular((12).r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: (10).h),
        child: Row(
          children: [
            Container(
              width: (32).w,
              height: (32).w,
              decoration: BoxDecoration(
                color: const Color(0xFFF0FBFC),
                borderRadius: BorderRadius.circular((8).r),
              ),
              child: Center(
                child: Image.asset(
                  iconAsset,
                  width: (16).w,
                  height: (16).w,
                  fit: BoxFit.contain,
                  color: cyanBrand,
                  errorBuilder: (_, error, stackTrace) =>
                      Icon(fallbackIcon, size: 16.sp, color: cyanBrand),
                ),
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w600,
                  color: darkTextColor,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: const Color(0xFF94A3B8),
              size: (20).sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9));
  }

  /// 5. Logout Card matching Figma
  Widget _buildLogoutCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _showLogoutDialog,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F5),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: const Color(0xFFFEE2E2), width: 1.0),
        ),
        child: Row(
          children: [
            Container(
              width: (36).w,
              height: (36).w,
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular((10).r),
              ),
              child: Center(
                child: Icon(
                  Icons.logout_rounded,
                  color: const Color(0xFFDC2626),
                  size: (18).sp,
                ),
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Logout',
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                  SizedBox(height: (1).h),
                  Text(
                    'Sign out of your account session',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w400,
                      color: subTextColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_rounded,
              color: const Color(0xFFDC2626),
              size: (18).sp,
            ),
          ],
        ),
      ),
    );
  }
}
