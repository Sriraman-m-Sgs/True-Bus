import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final Function(int)? onSwitchTab;

  const ProfileScreen({
    super.key,
    this.onBack,
    this.onSwitchTab,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Brand & Semantic Colors matching reference Figma screen
  static const Color cyanBrand = Color(0xFF00A3B4);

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
                        color: isDark ? const Color(0xFF475569) : const Color(0xFFDDDDDD),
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
                      color: isDark ? Colors.white : const Color(0xFF1E2022),
                    ),
                  ),
                  SizedBox(height: (8).h),
                  Divider(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                  _buildFaqItem(
                    'What does "Verified Documents" mean?',
                    'Our platform team verifies that the vehicle owner has submitted valid RC, commercial permit, insurance, and fitness certificate. We verify platform compliance; physical vehicle checks are not conducted.',
                    isDark,
                  ),
                  _buildFaqItem(
                    'How does Enquiry work?',
                    'True Travel is an enquiry and connection directory. When you submit an enquiry, vehicle owners receive your route and dates, and reply with indicative quotes directly.',
                    isDark,
                  ),
                  _buildFaqItem(
                    'Can I book or pay inside the app?',
                    'No. True Travel is enquiry-only. All payment terms, driver beta, and trip itineraries are settled directly between travellers and owners.',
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
              color: isDark ? Colors.white : const Color(0xFF1E2022),
            ),
          ),
          SizedBox(height: (4).h),
          Text(
            a,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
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
              color: isDark ? Colors.white : const Color(0xFF1E2022),
            ),
          ),
          content: Text(
            content,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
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

  /// Shows the Theme Selector Modal Bottom Sheet (Dark / Light toggle)
  void _showThemeDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Consumer<ThemeProvider>(
          builder: (context, themeProvider, _) {
            final isDark = themeProvider.isDark;
            final bg = isDark ? const Color(0xFF1E293B) : Colors.white;
            final textCol = isDark ? Colors.white : const Color(0xFF1E2022);

            return Container(
              padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (18).h),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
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
                    // Top drag pill
                    Container(
                      width: (40).w,
                      height: (4).h,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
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

                    // Light Mode option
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

                    // Dark Mode option
                    _buildThemeOptionTile(
                      icon: Icons.nightlight_round,
                      iconColor: const Color(0xFF00BDD6),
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
    final activeBorderColor = const Color(0xFF00BDD6);
    final borderColor = isSelected
        ? activeBorderColor
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));
    final tileBg = isSelected
        ? (isDark ? const Color(0xFF0F3B46) : const Color(0xFFF0FBFC))
        : (isDark ? const Color(0xFF0F172A) : Colors.white);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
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
                    : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
              ),
              child: Center(
                child: iconAsset != null
                    ? Image.asset(
                        iconAsset,
                        width: (20).w,
                        height: (20).w,
                        fit: BoxFit.contain,
                        color: iconColor,
                        errorBuilder: (_, error, stackTrace) => Icon(
                          icon,
                          size: (20).sp,
                          color: iconColor,
                        ),
                      )
                    : Icon(
                        icon,
                        size: (20).sp,
                        color: iconColor,
                      ),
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
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF1E2022),
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle_rounded,
                color: const Color(0xFF00BDD6),
                size: (22).sp,
              ),
          ],
        ),
      ),
    );
  }

  /// Shows the Logout Confirmation Dialog matching Frame 2147228964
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
                // Illustration matching Frame 2147228964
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

                // Title: Log Out?
                Text(
                  'Log Out?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (19).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E2022),
                  ),
                ),
                SizedBox(height: (8).h),

                // Subtitle: Are you sure you want to log out of your account?
                Text(
                  'Are you sure you want to log out\nof your account?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
                SizedBox(height: (24).h),

                // Action Buttons: Cancel and Logout side by side
                Row(
                  children: [
                    // Cancel button (white with cyan outline)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.pop(dialogCtx),
                        child: Container(
                          height: (44).h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular((22).r),
                            border: Border.all(
                              color: const Color(0xFF00BDD6),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF00BDD6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: (12).w),

                    // Logout button (cyan filled with logout icon and text)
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
                            color: const Color(0xFF00BDD6),
                            borderRadius: BorderRadius.circular((22).r),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00BDD6).withValues(alpha: 0.35),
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

    final isDark = context.watch<ThemeProvider>().isDark;
    final userProfile = context.watch<ProfileProvider>().profile;
    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final darkTextColor = isDark ? Colors.white : const Color(0xFF1E2022);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final iconBoxBg = isDark ? const Color(0xFF0F3B46) : const Color(0xFFF0FBFC);
    final subTextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF8C98A4);

    return Scaffold(
      backgroundColor: scaffoldBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top App Bar: Back Arrow + "Profile" Title
            _buildTopAppBar(darkTextColor),

            // Scrollable Content matching Profile Screen Frame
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
                    // 1. Profile Header Card (Avatar, Welcome text, Traveller Badge, Edit Profile button)
                    _buildProfileHeaderCard(
                      userProfile: userProfile,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      darkTextColor: darkTextColor,
                      isDark: isDark,
                    ),

                    SizedBox(height: (20).h),

                    // 2. Personal Information Card
                    _buildPersonalInformationCard(
                      userProfile: userProfile,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      darkTextColor: darkTextColor,
                      subTextColor: subTextColor,
                      iconBoxBg: iconBoxBg,
                      isDark: isDark,
                    ),

                    SizedBox(height: (20).h),

                    // 3. Support & Settings Section Card
                    _buildSupportAndSettingsSection(
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      darkTextColor: darkTextColor,
                      isDark: isDark,
                    ),

                    SizedBox(height: (20).h),

                    // 4. Logout Card
                    _buildLogoutCard(isDark),

                    SizedBox(
                      height: (32).h + MediaQuery.paddingOf(context).bottom,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Top App Bar with back button and screen title
  Widget _buildTopAppBar(Color darkTextColor) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (widget.onBack != null) {
                widget.onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: EdgeInsets.all((6).w),
              child: Icon(
                Icons.arrow_back,
                color: darkTextColor,
                size: (22).sp,
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Text(
            'Profile',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Profile Header Card matching reference screenshot
  Widget _buildProfileHeaderCard({
    required UserProfile userProfile,
    required Color cardBg,
    required Color cardBorder,
    required Color darkTextColor,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: (22).h, horizontal: (16).w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: (10).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        children: [
          // Circular Avatar Image (Sanjay avatar centered)
          ClipOval(
            child: (userProfile.avatarFilePath != null &&
                    File(userProfile.avatarFilePath!).existsSync())
                ? Image.file(
                    File(userProfile.avatarFilePath!),
                    width: (78).w,
                    height: (78).w,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, error, stackTrace) => Image.asset(
                      userProfile.avatarAsset,
                      width: (78).w,
                      height: (78).w,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  )
                : Image.asset(
                    userProfile.avatarAsset,
                    width: (78).w,
                    height: (78).w,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (_, error, stackTrace) => Container(
                      width: (78).w,
                      height: (78).w,
                      color: const Color(0xFFE2E8F0),
                      child: Icon(
                        Icons.person_rounded,
                        size: 42.sp,
                        color: cyanBrand,
                      ),
                    ),
                  ),
          ),

          SizedBox(height: (14).h),

          // "Welcome, {name} !"
          Text(
            userProfile.name.trim().isNotEmpty
                ? 'Welcome, ${userProfile.name.trim().split(RegExp(r'\s+')).first} !'
                : 'Welcome !',
            style: GoogleFonts.poppins(
              fontSize: (17).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),

          SizedBox(height: (8).h),

          // Badge: "Traveller" Pill (matching UI)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (14).w,
              vertical: (3.5).h,
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F3B46) : const Color(0xFFDDF6F9),
              borderRadius: BorderRadius.circular((14).r),
            ),
            child: Text(
              'Traveller',
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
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
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE6F5F7),
                borderRadius: BorderRadius.circular((20).r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.04),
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
                    decoration: const BoxDecoration(
                      color: Color(0xFFCACACA),
                      shape: BoxShape.circle,
                    ),
                    padding: EdgeInsets.all((3.5).w),
                    child: Center(
                      child: Image.asset(
                        'Assets/traveller_module/profile_assets/edit_icon_3.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, stackTrace) => Icon(
                          Icons.edit_rounded,
                          size: 11.sp,
                          color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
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
                      color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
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
  Widget _buildPersonalInformationCard({
    required UserProfile userProfile,
    required Color cardBg,
    required Color cardBorder,
    required Color darkTextColor,
    required Color subTextColor,
    required Color iconBoxBg,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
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
            iconAsset: 'Assets/traveller_module/profile_assets/person_icon_2.png',
            fallbackIcon: Icons.person_outline_rounded,
            label: 'Full Name',
            value: userProfile.name,
            subTextColor: subTextColor,
            darkTextColor: darkTextColor,
            iconBoxBg: iconBoxBg,
            isDark: isDark,
          ),
          SizedBox(height: (14).h),

          // Mobile Number
          _buildInfoRow(
            iconAsset: 'Assets/traveller_module/profile_assets/phone_icon_4.png',
            fallbackIcon: Icons.phone_outlined,
            label: 'Mobile Number',
            value: userProfile.phone,
            subTextColor: subTextColor,
            darkTextColor: darkTextColor,
            iconBoxBg: iconBoxBg,
            isDark: isDark,
          ),
          SizedBox(height: (14).h),

          // Email Address
          _buildInfoRow(
            iconAsset: 'Assets/traveller_module/profile_assets/mail_icon_2.png',
            fallbackIcon: Icons.mail_outline_rounded,
            label: 'Email Address',
            value: userProfile.email,
            subTextColor: subTextColor,
            darkTextColor: darkTextColor,
            iconBoxBg: iconBoxBg,
            isDark: isDark,
          ),
          SizedBox(height: (14).h),

          // Location
          _buildInfoRow(
            iconAsset: 'Assets/traveller_module/profile_assets/location_icon_3.png',
            fallbackIcon: Icons.location_on_outlined,
            label: 'Location',
            value: userProfile.location,
            subTextColor: subTextColor,
            darkTextColor: darkTextColor,
            iconBoxBg: iconBoxBg,
            isDark: isDark,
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
    required Color subTextColor,
    required Color darkTextColor,
    required Color iconBoxBg,
    required bool isDark,
  }) {
    return Row(
      children: [
        Container(
          width: (34).w,
          height: (34).w,
          decoration: BoxDecoration(
            color: iconBoxBg,
            borderRadius: BorderRadius.circular((8).r),
          ),
          child: Center(
            child: Image.asset(
              iconAsset,
              width: (16).w,
              height: (16).w,
              fit: BoxFit.contain,
              color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
              errorBuilder: (_, error, stackTrace) => Icon(
                fallbackIcon,
                size: 16,
                color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
              ),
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

  /// 3. Support & Settings Section Card
  Widget _buildSupportAndSettingsSection({
    required Color cardBg,
    required Color cardBorder,
    required Color darkTextColor,
    required bool isDark,
  }) {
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
            color: cardBg,
            borderRadius: BorderRadius.circular((18).r),
            border: Border.all(color: cardBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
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
                darkTextColor: darkTextColor,
                isDark: isDark,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notifications are up to date.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              _buildDivider(isDark),

              // 2. Theme
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/theme_icon_1.png',
                fallbackIcon: Icons.wb_sunny_outlined,
                title: 'Theme',
                darkTextColor: darkTextColor,
                isDark: isDark,
                onTap: _showThemeDialog,
              ),
              _buildDivider(isDark),

              // 3. Help & Support
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/contact_icon_1.png',
                fallbackIcon: Icons.headset_mic_outlined,
                title: 'Help & Support',
                darkTextColor: darkTextColor,
                isDark: isDark,
                onTap: _showFaqDialog,
              ),
              _buildDivider(isDark),

              // 4. About True Travel
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/issue_icon_3.png',
                fallbackIcon: Icons.info_outline_rounded,
                title: 'About True Travel',
                darkTextColor: darkTextColor,
                isDark: isDark,
                onTap: () {
                  _showDisclaimerDialog(
                    'About True Travel',
                    'True Travel is a premier Tamil Nadu vehicle discovery and booking enquiry platform connecting travelers with verified bus and tempo operators.',
                  );
                },
              ),
              _buildDivider(isDark),

              // 5. Privacy Policy
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/safety_icon_2.png',
                fallbackIcon: Icons.shield_outlined,
                title: 'Privacy Policy',
                darkTextColor: darkTextColor,
                isDark: isDark,
                onTap: () {
                  _showDisclaimerDialog(
                    'Privacy Policy',
                    'Your personal data is encrypted and securely stored. We never sell your personal information or contact details to third parties.',
                  );
                },
              ),
              _buildDivider(isDark),

              // 6. Terms & Conditions
              _buildSettingItem(
                iconAsset: 'Assets/traveller_module/profile_assets/document_icon_2.png',
                fallbackIcon: Icons.description_outlined,
                title: 'Terms & Conditions',
                darkTextColor: darkTextColor,
                isDark: isDark,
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
    required Color darkTextColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular((8).r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: (8).h),
        child: Row(
          children: [
            Container(
              width: (32).w,
              height: (32).w,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F3B46) : const Color(0xFFF0FBFC),
                borderRadius: BorderRadius.circular((8).r),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                ),
              ),
              child: Center(
                child: Image.asset(
                  iconAsset,
                  width: (16).w,
                  height: (16).w,
                  fit: BoxFit.contain,
                  color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
                  errorBuilder: (_, error, stackTrace) => Icon(
                    fallbackIcon,
                    size: 16,
                    color: isDark ? const Color(0xFF6ECAD6) : cyanBrand,
                  ),
                ),
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
                  color: darkTextColor,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
              size: (18).sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 0.6,
      color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
    );
  }

  /// 4. Logout Card matching reference screenshot
  Widget _buildLogoutCard(bool isDark) {
    return GestureDetector(
      onTap: _showLogoutDialog,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2D1B20) : const Color(0xFFFFF6F6),
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(
            color: isDark ? const Color(0xFF4C2227) : const Color(0xFFFFE4E4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: (34).w,
              height: (34).w,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF4C2227) : const Color(0xFFFFECEC),
                borderRadius: BorderRadius.circular((8).r),
              ),
              child: Center(
                child: Image.asset(
                  'Assets/traveller_module/profile_assets/logout_icon_1.png',
                  width: (16).w,
                  height: (16).w,
                  fit: BoxFit.contain,
                  color: const Color(0xFFE53935),
                  errorBuilder: (_, error, stackTrace) => const Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: Color(0xFFE53935),
                  ),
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
                      fontSize: (13).sp,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1E2022),
                    ),
                  ),
                  SizedBox(height: (1).h),
                  Text(
                    'Sign out of your account session',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w400,
                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF8C98A4),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_rounded,
              color: const Color(0xFFE53935),
              size: (18).sp,
            ),
          ],
        ),
      ),
    );
  }
}
