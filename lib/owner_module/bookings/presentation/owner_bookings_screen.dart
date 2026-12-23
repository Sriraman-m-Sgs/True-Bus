import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_confirmed_trip_details_screen.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Screen for Owner Bookings Tab matching Figma "Android Large - 31"
class OwnerBookingsScreen extends StatelessWidget {
  final VoidCallback? onBack;
  final bool showBottomNav;
  final ValueChanged<int>? onTabTap;
  final VoidCallback? onAddTap;

  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color buttonTeal = Color(0xFF43B5B8);

  const OwnerBookingsScreen({
    super.key,
    this.onBack,
    this.showBottomNav = false,
    this.onTabTap,
    this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final Widget content = Column(
      children: [
        // 1. Top App Bar: Back arrow + "Bookings" title
        _buildTopBar(context),

        // 2. Scrollable Cards List
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: (16).w,
                  vertical: (12).h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card 1: Booking Request
                    _buildBookingRequestCard(context),

                    SizedBox(height: (16).h),

                    // Card 2: Upcoming Trip
                    _buildUpcomingTripCard(context),

                    // Bottom spacer for comfortable scrolling above the bottom navigation bar
                    SizedBox(height: (100).h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    if (showBottomNav) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        extendBody: true,
        body: SafeArea(
          bottom: false,
          child: content,
        ),
        bottomNavigationBar: OwnerBottomNavigationBar(
          currentIndex: 1,
          onTap: (index) {
            if (index == 0) {
              if (onBack != null) {
                onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            } else if (onTabTap != null) {
              onTabTap!(index);
            }
          },
          onAddTap: onAddTap ?? () {},
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: content,
    );
  }

  /// Top Bar with back button and left-aligned "Bookings" title
  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (4).w, vertical: (4).h),
      color: Colors.white,
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: darkText,
              size: (22).sp,
            ),
            onPressed: () {
              if (onBack != null) {
                onBack!();
              } else if (Navigator.canPop(context)) {
                Navigator.of(context).pop();
              }
            },
          ),
          SizedBox(width: (4).w),
          Text(
            'Bookings',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  /// Card 1: "Booking Request" synchronized with [OwnerDashboardProvider.bookingRequestStatus]
  Widget _buildBookingRequestCard(BuildContext context) {
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final String status = dashboardProvider.bookingRequestStatus;
    final String? declineReason = dashboardProvider.declineReason;

    final String statusLabel = status == 'approved'
        ? 'Approved'
        : (status == 'declined' ? 'Declined' : 'Pending Review');
    final Color statusBgColor = status == 'approved'
        ? const Color(0xFFDCFCE7)
        : (status == 'declined'
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFFEF3C7));
    final Color statusTextColor = status == 'approved'
        ? const Color(0xFF16A34A)
        : (status == 'declined'
            ? const Color(0xFFDC2626)
            : const Color(0xFFD97706));

    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Orange Calendar Icon + "Booking Request" + Live Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Image.asset(
                      'Assets/owner_module/owner_homescreen_assets/date_with_time_icon.png',
                      width: (18).w,
                      height: (18).w,
                      fit: BoxFit.cover,
                      color: const Color(0xFFEA580C),
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.calendar_month_outlined,
                        color: const Color(0xFFEA580C),
                        size: (18).sp,
                      ),
                    ),
                    SizedBox(width: (8).w),
                    Flexible(
                      child: Text(
                        'Booking Request',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: (8).w),
              Container(
                key: const ValueKey('bookings_request_status_badge'),
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Content Row: Thumbnail + Route & Details
          _buildTripContentRow(
            route: 'Coimbatore → Ooty',
            dateTime: 'Nov 22, 2026 · 07:00 AM',
            vehicleSpecs: 'Tempo Traveller · 17 Seats',
          ),

          if (status == 'declined' &&
              declineReason != null &&
              declineReason.trim().isNotEmpty) ...[
            SizedBox(height: (8).h),
            Text(
              'Reason: ${declineReason.trim()}',
              style: GoogleFonts.poppins(
                fontSize: (10.5).sp,
                color: const Color(0xFFDC2626),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],

          SizedBox(height: (14).h),

          // Full-width "View details" Button matching Figma UI (navigates to OwnerBookingDetailsScreen)
          _buildViewDetailsButton(
            context,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const OwnerBookingDetailsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Card 2: "Upcoming Trip" with cyan navigation icon, Confirmed badge & View details button
  Widget _buildUpcomingTripCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Cyan Navigation Icon + "Upcoming Trip" + "Confirmed" Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.near_me_outlined,
                      color: cyanBrand,
                      size: (18).sp,
                    ),
                    SizedBox(width: (8).w),
                    Flexible(
                      child: Text(
                        'Upcoming Trip',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: (8).w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Text(
                  'Confirmed',
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF16A34A),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Content Row: Thumbnail + Route & Details
          _buildTripContentRow(
            route: 'Coimbatore → Ooty',
            dateTime: 'Nov 22, 2026 · 07:00 AM',
            vehicleSpecs: 'Tempo Traveller · 17 Seats',
          ),

          SizedBox(height: (14).h),

          // Full-width "View details" Button matching Figma UI
          _buildViewDetailsButton(
            context,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) =>
                      const OwnerConfirmedTripDetailsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Shared Content Row: Van thumbnail on left + Route and specs on right
  Widget _buildTripContentRow({
    required String route,
    required String dateTime,
    required String vehicleSpecs,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Van Thumbnail Container
        Container(
          width: (78).w,
          height: (58).h,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular((10).r),
          ),
        
          child: Center(
            child: Image.asset(
              'Assets/traveller_module/home_assets/tembo_image_1.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Image.asset(
                'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
                fit: BoxFit.fill,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: (78).w,
                  height: (58).h,
                  color: const Color(0xFFE2E8F0),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: (12).w),

        // Route & Details
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                route,
                style: GoogleFonts.poppins(
                  fontSize: (13.5).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              SizedBox(height: (4).h),
              Row(
                children: [
                  Image.asset(
                    'Assets/owner_module/owner_homescreen_assets/date_icon_2.png',
                    width: (13).w,
                    height: (13).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.calendar_today_outlined,
                      size: (11.5).sp,
                      color: cyanBrand,
                    ),
                  ),
                  SizedBox(width: (4).w),
                  Expanded(
                    child: Text(
                      dateTime,
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: (3).h),
              Row(
                children: [
                  Image.asset(
                    'Assets/traveller_module/home_assets/main_van_icon.png',
                    width: (13).w,
                    height: (13).w,
                    fit: BoxFit.contain,
                    color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_outlined,
                      size: (12).sp,
                      color: cyanBrand,
                    ),
                  ),
                  SizedBox(width: (4).w),
                  Expanded(
                    child: Text(
                      vehicleSpecs,
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Full-width "View details" button with rounded pill borders
  Widget _buildViewDetailsButton(
    BuildContext context, {
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: (38).h,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonTeal,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((20).r),
          ),
        ),
        onPressed: onPressed,
        child: Text(
          'View details',
          style: GoogleFonts.poppins(
            fontSize: (13).sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
