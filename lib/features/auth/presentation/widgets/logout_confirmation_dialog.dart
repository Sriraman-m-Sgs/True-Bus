import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Displays the shared Figma-styled Logout confirmation dialog for both Owner
/// and Customer modules, invoking API `2502`, resetting authenticated Provider
/// state, and navigating to [LoginScreen] only on confirmed/expired logout.
Future<void> showLogoutConfirmationDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: const Color(0xFF333333).withValues(alpha: 0.72),
    builder: (dialogCtx) => _LogoutConfirmationDialog(hostContext: context),
  );
}

class _LogoutConfirmationDialog extends StatefulWidget {
  final BuildContext hostContext;

  const _LogoutConfirmationDialog({required this.hostContext});

  @override
  State<_LogoutConfirmationDialog> createState() =>
      _LogoutConfirmationDialogState();
}

class _LogoutConfirmationDialogState extends State<_LogoutConfirmationDialog> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);

  bool _isSubmitting = false;
  String? _errorMessage;

  void _resetAuthenticatedProviders({
    ProfileProvider? profileProvider,
    WishlistProvider? wishlistProvider,
    EnquiryProvider? enquiryProvider,
    BookingProvider? bookingProvider,
    OwnerVehicleListingProvider? ownerListingProvider,
    OwnerDashboardProvider? ownerDashboardProvider,
    TravellerHomeProvider? travellerHomeProvider,
  }) {
    profileProvider?.resetAuthenticatedState();
    wishlistProvider?.clearSessionState();
    enquiryProvider?.clearSessionState();
    bookingProvider?.clearSessionState();
    ownerListingProvider?.clearAuthenticatedOwnerState();
    ownerDashboardProvider?.resetSessionState();
    travellerHomeProvider?.switchToHome();
  }

  Future<void> _handleConfirmLogout() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final hostContext = widget.hostContext;
    final authProvider = hostContext.read<AuthProvider>();
    ProfileProvider? profileProvider;
    try {
      profileProvider = hostContext.read<ProfileProvider>();
    } catch (_) {}
    WishlistProvider? wishlistProvider;
    try {
      wishlistProvider = hostContext.read<WishlistProvider>();
    } catch (_) {}
    OwnerVehicleListingProvider? ownerListingProvider;
    try {
      ownerListingProvider = hostContext.read<OwnerVehicleListingProvider>();
    } catch (_) {}
    OwnerDashboardProvider? ownerDashboardProvider;
    try {
      ownerDashboardProvider = hostContext.read<OwnerDashboardProvider>();
    } catch (_) {}
    TravellerHomeProvider? travellerHomeProvider;
    try {
      travellerHomeProvider = hostContext.read<TravellerHomeProvider>();
    } catch (_) {}
    EnquiryProvider? enquiryProvider;
    try {
      enquiryProvider = hostContext.read<EnquiryProvider>();
    } catch (_) {}
    BookingProvider? bookingProvider;
    try {
      bookingProvider = hostContext.read<BookingProvider>();
    } catch (_) {}
    final navigator = Navigator.of(hostContext, rootNavigator: true);

    final outcome = await authProvider.performLogout();
    if (!mounted) return;

    if (!outcome.shouldNavigateToLogin) {
      setState(() {
        _isSubmitting = false;
        _errorMessage = outcome.message;
      });
      return;
    }

    _resetAuthenticatedProviders(
      profileProvider: profileProvider,
      wishlistProvider: wishlistProvider,
      enquiryProvider: enquiryProvider,
      bookingProvider: bookingProvider,
      ownerListingProvider: ownerListingProvider,
      ownerDashboardProvider: ownerDashboardProvider,
      travellerHomeProvider: travellerHomeProvider,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }

    final feedbackMsg = outcome.message;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );

    if (feedbackMsg.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navCtx = navigator.context;
        if (!navCtx.mounted) return;
        ScaffoldMessenger.maybeOf(navCtx)?.showSnackBar(
          SnackBar(
            content: Text(feedbackMsg),
            backgroundColor: outcome.success
                ? const Color(0xFF059669)
                : const Color(0xFFD97706),
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    return PopScope(
      canPop: !_isSubmitting,
      child: Dialog(
        backgroundColor: Colors.white,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(
          horizontal: (24).w,
          vertical: (16).h,
        ),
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
                if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                  SizedBox(height: (14).h),
                  Container(
                    key: const ValueKey('logout_error_message'),
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: (12).w,
                      vertical: (8).h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular((10).r),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: (24).h),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap:
                            _isSubmitting ? null : () => Navigator.pop(context),
                        child: Container(
                          height: (44).h,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular((22).r),
                            border: Border.all(
                              color: _isSubmitting
                                  ? cyanBrand.withValues(alpha: 0.4)
                                  : cyanBrand,
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w600,
                                color: _isSubmitting
                                    ? cyanBrand.withValues(alpha: 0.4)
                                    : cyanBrand,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: (12).w),
                    Expanded(
                      child: GestureDetector(
                        key: const ValueKey('confirm_logout_button'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _isSubmitting ? null : _handleConfirmLogout,
                        child: Container(
                          height: (44).h,
                          decoration: BoxDecoration(
                            color: _isSubmitting
                                ? cyanBrand.withValues(alpha: 0.72)
                                : cyanBrand,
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
                              if (_isSubmitting) ...[
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    key: ValueKey('logout_loading_indicator'),
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: (8).w),
                                Flexible(
                                  child: Text(
                                    'Logging out...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: (12.5).sp,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ] else ...[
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
      ),
    );
  }
}

