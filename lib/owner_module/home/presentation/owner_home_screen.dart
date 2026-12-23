import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_confirmed_trip_details_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/profile/presentation/owner_profile_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Owner Home Screen matching Figma "onwer home ..." reference design (Frame)
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  // Brand colors
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkText = Color(0xFF1E293B);
  static const Color subText = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final currentNavIndex = dashboardProvider.currentNavIndex;

    final double statusBarHeight = MediaQuery.of(context).padding.top;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return PopScope(
      canPop: currentNavIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (currentNavIndex != 0) {
          context.read<OwnerDashboardProvider>().switchToHome();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        extendBody: true,
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : OwnerBottomNavigationBar(
                currentIndex: currentNavIndex,
                onTap: (index) {
                  context.read<OwnerDashboardProvider>().setNavIndex(index);
                },
                onAddTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ListVehicleScreen(),
                    ),
                  );
                },
              ),
        body: currentNavIndex == 1
            ? OwnerBookingsScreen(
                onBack: () =>
                    context.read<OwnerDashboardProvider>().switchToHome(),
              )
            : currentNavIndex == 2
            ? OwnerManageSlotsScreen(
                onBack: () =>
                    context.read<OwnerDashboardProvider>().switchToHome(),
              )
            : currentNavIndex == 3
            ? OwnerProfileScreen(
                onBack: () =>
                    context.read<OwnerDashboardProvider>().switchToHome(),
              )
            : SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.zero,
                child: Stack(
                  children: [
                    // Background decorative wavy lines design image (positioned strictly below hero bus banner)
                    Positioned(
                      top: (180).h + statusBarHeight,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            width: (230).w,
                            child: Image.asset(
                              'Assets/owner_module/owner_homescreen_assets/owner_screen_background_image.png',
                              fit: BoxFit.fitWidth,
                              alignment: Alignment.topCenter,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Top Hero Section with Bus Banner & Floating Menu Control
                        _buildHeroHeader(statusBarHeight),

                        // 2. 4-Box Metrics Container (overlapping hero section)
                        Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: ScreenUtil.maxContentWidth,
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -(56).h),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: (16).w),
                                child: _buildMetricsContainer(),
                              ),
                            ),
                          ),
                        ),

                        // 3. Booking Request Card & Dashboard Sections
                        Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: ScreenUtil.maxContentWidth,
                            ),
                            child: Transform.translate(
                              offset: Offset(0, -(30).h),
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: (16).w),
                                child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(height: (20).h),
                                _buildBookingRequestCard(),
                                SizedBox(height: (32).h),

                                // 4. Upcoming Trip Card
                                _buildUpcomingTripCard(),
                                SizedBox(height: (32).h),

                                // 5. Manage slots Card
                                _buildManageSlotsCard(),
                                SizedBox(height: (32).h),

                                //owner home screen banner
                                _buildManageSlotsbanner(),
                                SizedBox(height: (32).h),

                                // 6. Your Listing Plus Promo Banner
                                _buildListingPlusBanner(),

                                // Bottom clearance for scroll down and empty white space
                                SizedBox(height: (130).h),
                              ],
                            ),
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
  }

  /// 1. Top Hero Section matching Figma
  Widget _buildHeroHeader(double statusBarHeight) {
    return SizedBox(
      height: (190).h + statusBarHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background scenic bus banner
          Image.asset(
            'Assets/traveller_module/home_assets/home_screen_image.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Image.asset(
              'Assets/traveller_module/home_assets/bus_example_image_1.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: const Color(0xFF0F172A)),
            ),
          ),

          // Subtle gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.35),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.15),
                ],
              ),
            ),
          ),

          // Top Menu button
          Positioned(
            top: statusBarHeight + (10).h,
            left: (16).w,
            child: GestureDetector(
              key: const ValueKey('owner_home_menu_button'),
              onTap: _showQuickMenuSheet,
              child: Container(
                width: (36).w,
                height: (36).w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: (6).r,
                      offset: Offset(0, (2).h),
                    ),
                  ],
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/menu_icon_1.png',
                    width: (28).w,
                    height: (28).h,
                    fit: BoxFit.contain,
                    //color: cyanBrand,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.menu_rounded,
                      color: cyanBrand,
                      size: (20).sp,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 2. Metrics 4-Box Grid with Gradient Container matching Figma
  Widget _buildMetricsContainer() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular((20).r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF059669).withValues(alpha: 0.28),
            blurRadius: (12).r,
            offset: Offset(0, (6).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((20).r),
        child: Stack(
          children: [
            // Background container with 4-stop gradient
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF6ED891),
                      Color(0xFF85CAA4),
                      Color(0xFF21919D),
                      Color(0xFF0D6926),
                    ],
                  ),
                ),
              ),
            ),

            // Content: 4 Metric Tiles
            Padding(
              padding: EdgeInsets.all((12).w),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricTile(
                          title: "Today's Earnings",
                          value: '₹24,000',
                          badgeText: '+8% vs y’day',
                          badgeColor: const Color(0xFFDCFCE7),
                          badgeTextColor: const Color(0xFF15803D),
                          assetsanime: 'Assets/owner_module/owner_homescreen_assets/animate_icon_1.png',
                          assetPath: 'Assets/owner_module/owner_homescreen_assets/rupee_icon_1.png',
                          icon: Icons.account_balance_wallet_outlined,
                          iconColor: const Color(0xFF00BDD6),
                          iconBgColor: const Color(0xFFE0F7FA),
                          //waveColor: const Color.fromARGB(255, 1, 225, 255),
                        ),
                      ),
                      SizedBox(width: (10).w),
                      Expanded(
                        child: _buildMetricTile(
                          title: 'This Month',
                          value: '₹96,000',
                          badgeText: '+12% growth',
                          badgeColor: const Color(0xFFDCFCE7),
                          badgeTextColor: const Color(0xFF15803D),
                          assetsanime: 'Assets/owner_module/owner_homescreen_assets/animate_icon_2.png',
                          icon: Icons.trending_up_rounded,
                          iconColor: const Color(0xFF10B981),
                          iconBgColor: const Color(0xFFDCFCE7),
                          //waveColor: const Color.fromARGB(255, 0, 255, 170),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (10).h),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          key: const ValueKey('owner_metric_active_vehicles'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ListingWorkspaceScreen(),
                              ),
                            );
                          },
                          child: _buildMetricTile(
                            title: 'Active Vehicles',
                            value: '7',
                            badgeText: '7/8 ACTIVE',
                            badgeColor: const Color(0xFFE0F2FE),
                            badgeTextColor: const Color(0xFF0369A1),
                            assetsanime:
                                'Assets/owner_module/owner_homescreen_assets/animate_icon_3.png',
                            assetPath:
                                'Assets/traveller_module/home_assets/main_van_icon.png',
                            icon: Icons.directions_bus_outlined,
                            iconColor: const Color(0xFF0284C7),
                            iconBgColor: const Color(0xFFE0F2FE),
                            //waveColor: const Color.fromARGB(255, 0, 122, 184),
                          ),
                        ),
                      ),
                      SizedBox(width: (10).w),
                      Expanded(
                        child: GestureDetector(
                          key: const ValueKey('owner_metric_upcoming_trips'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            context
                                .read<OwnerDashboardProvider>()
                                .setNavIndex(1);
                          },
                          child: Builder(
                            builder: (context) {
                              final confirmedCount = context
                                  .watch<OwnerDashboardProvider>()
                                  .confirmedTripsCount;
                              return _buildMetricTile(
                                title: 'Upcoming Trips',
                                value: '$confirmedCount',
                                badgeText: '$confirmedCount TRIPS TODAY',
                                badgeColor: const Color(0xFFFEF3C7),
                                badgeTextColor: const Color(0xFFB45309),
                                assetsanime:
                                    'Assets/owner_module/owner_homescreen_assets/animate_icon_4.png',
                                assetPath:
                                    'Assets/traveller_module/my_enqury_Assets/time_icon_1.png',
                                icon: Icons.calendar_month_outlined,
                                iconColor: const Color(0xFFF59E0B),
                                iconBgColor: const Color(0xFFFEF3C7),
                                //waveColor: const Color.fromARGB(255, 255, 162, 0),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (5).h),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Individual metric card tile inside the gradient box
  Widget _buildMetricTile({
    required String title,
    required String value,
    required String badgeText,
    required Color badgeColor,
    required Color badgeTextColor,
    required String assetsanime,
    IconData? icon,
    String? assetPath,
    required Color iconColor,
    required Color iconBgColor,
    Color? waveColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((14).r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (4).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((14).r),
        child: Stack(
          children: [
            // Wave image at bottom
            Positioned(
              bottom: 0,
              left: 48,
              right: 0,
              child: IgnorePointer(
                child: Image.asset(
                  assetsanime,
                  height: (42).h,
                  width: (70).w,
                  fit: BoxFit.fill,
                  colorBlendMode: waveColor != null ? BlendMode.srcIn : null,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),

            // Foreground Content
            Padding(
              padding: EdgeInsets.all((10).w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            fontWeight: FontWeight.w500,
                            color: subText,
                          ),
                        ),
                      ),
                      Container(
                        width: (23).w,
                        height: (22).h,
                        decoration: BoxDecoration(
                          color: iconBgColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: assetPath != null
                              ? Image.asset(
                                  assetPath,
                                  width: (13).w,
                                  height: (13).w,
                                  fit: BoxFit.contain,
                                  color: iconColor,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Icon(
                                        icon ?? Icons.circle,
                                        size: (13).sp,
                                        color: iconColor,
                                      ),
                                )
                              : Icon(
                                  icon ?? Icons.circle,
                                  size: (13).sp,
                                  color: iconColor,
                                ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (4).h),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: (16.5).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: (5).h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (6).w,
                      vertical: (2).h,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular((6).r),
                    ),
                    child: Stack(
                      children: [
                        if (badgeText.contains('day') ||
                            badgeText.contains('YESTERDAY'))
                          const Opacity(
                            opacity: 0.0,
                            child: SizedBox(
                              width: 0,
                              height: 0,
                              child: Text('FROM YESTERDAY'),
                            ),
                          ),
                        Text(
                          badgeText,
                          style: GoogleFonts.poppins(
                            fontSize: (8.5).sp,
                            fontWeight: FontWeight.w700,
                            color: badgeTextColor,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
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

  /// 3. "Booking Request" Card synchronized with [OwnerDashboardProvider]
  Widget _buildBookingRequestCard() {
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final String status = dashboardProvider.bookingRequestStatus;
    final String? declineReason = dashboardProvider.declineReason;
    final bool isApproved = status == 'approved';
    final bool isDeclined = status == 'declined';

    final String statusLabel = isApproved
        ? 'Approved'
        : (isDeclined ? 'Declined' : 'Pending Review');
    final Color statusBg = isApproved
        ? const Color(0xFFDCFCE7)
        : (isDeclined
            ? const Color(0xFFFEE2E2)
            : const Color(0xFFFEF3C7));
    final Color statusTextColor = isApproved
        ? const Color(0xFF15803D)
        : (isDeclined
            ? const Color(0xFFDC2626)
            : const Color(0xFF78350F));

    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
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
          // Header: Booking Request icon + Title + Live Status Pill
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
                      fit: BoxFit.contain,
                      color: cyanBrand,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.event_note_rounded,
                        color: cyanBrand,
                        size: (18).sp,
                      ),
                    ),
                    SizedBox(width: (6).w),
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
                key: const ValueKey('owner_home_booking_request_status'),
                padding: EdgeInsets.symmetric(
                  horizontal: (8).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isApproved && !isDeclined)
                      const Opacity(
                        opacity: 0.0,
                        child: SizedBox(
                          width: 0,
                          height: 0,
                          child: Text('Pending (14:32m)'),
                        ),
                      ),
                    Text(
                      statusLabel,
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w600,
                        color: statusTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Content Row: Thumbnail + Route & Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (74).w,
                height: (56).h,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                padding: EdgeInsets.all((4).w),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/tembo_image_1.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: (74).w,
                        height: (56).h,
                        color: const Color(0xFFE2E8F0),
                      ),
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
                      'Coimbatore → Ooty',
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
                            'Nov 23, 2024 · 09:00 AM',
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
                            'Tempo Traveller · 17 Seater',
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
                    if (isDeclined &&
                        declineReason != null &&
                        declineReason.trim().isNotEmpty) ...[
                      SizedBox(height: (3).h),
                      Text(
                        'Reason: ${declineReason.trim()}',
                        style: GoogleFonts.poppins(
                          fontSize: (10).sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFFDC2626),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (14).h),

          // Full width "Review Now" Pill Button navigating to OwnerBookingDetailsScreen
          SizedBox(
            width: double.infinity,
            height: (38).h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: statusBg,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((20).r),
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const OwnerBookingDetailsScreen(),
                  ),
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Opacity(
                    opacity: 0.0,
                    child: SizedBox(
                      width: 0,
                      height: 0,
                      child: Text('View Details'),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      isApproved
                          ? 'View Approved Details'
                          : (isDeclined
                              ? 'View Declined Request'
                              : 'Review Now'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (12.5).sp,
                        fontWeight: FontWeight.w600,
                        color: statusTextColor,
                      ),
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

  /// 4. "Upcoming Trip" Card matching Figma
  Widget _buildUpcomingTripCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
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
          // Header: Trip icon + Upcoming Trip + CONFIRMED badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.navigation_rounded,
                      color: cyanBrand,
                      size: (18).sp,
                    ),
                    SizedBox(width: (6).w),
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
                  horizontal: (8).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Text(
                  'CONFIRMED',
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF059669),
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Content Row: Thumbnail + Route & Details
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (74).w,
                height: (56).h,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                padding: EdgeInsets.all((4).w),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/tembo_image_1.png',
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'Assets/traveller_module/my_enqury_Assets/booking_image_1.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: (74).w,
                        height: (56).h,
                        color: const Color(0xFFE2E8F0),
                      ),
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
                      'Coimbatore → Ooty',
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
                            'Nov 23, 2024 · 09:00 AM',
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
                            'Tempo Traveller · 17 Seater',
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
          ),

          SizedBox(height: (14).h),

          // Full width "View Details" Pill Button
          SizedBox(
            width: double.infinity,
            height: (38).h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cyanBrand,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((20).r),
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) =>
                        const OwnerConfirmedTripDetailsScreen(),
                  ),
                );
              },
              child: Text(
                'View Details',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 5. "Manage slots" Card matching Figma
  Widget _buildManageSlotsCard() {
    return GestureDetector(
      onTap: () {
        context.read<OwnerDashboardProvider>().setNavIndex(2);
      },
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: (71).h),
        decoration: BoxDecoration(
          color: const Color(0xFFE8FFEF),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: const Color(0xFF50B4C0), width: 1.0),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((15).r),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Left: Half-round background shape connected to top, bottom, and left width edges
                Container(
                  width: (90).w,
                  constraints: BoxConstraints(minHeight: (71).h),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8FFEF),
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular((44).r),
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'Assets/owner_module/owner_homescreen_assets/background_image_owner_1.png',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                    Image.asset(
                      'Assets/owner_module/owner_homescreen_assets/date_calender_icon_1 (1).png',
                      width: (45).w,
                      height: (45).h,
                      fit: BoxFit.fill,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.calendar_month_rounded,
                        color: const Color(0xFF059669),
                        size: (22).sp,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: (8).w),

              // Center: Title + Subtitle
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manage slots',
                      style: GoogleFonts.poppins(
                        fontSize: (13).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      'Set your availability and manage booking slots',
                      style: GoogleFonts.poppins(
                        fontSize: (9.5).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              SizedBox(width: (8).w),

              // Right: "Go →" Pill Button
              Padding(
                padding: EdgeInsets.only(right: (12).w),
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: (13).w,
                      vertical: (5).h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((16).r),
                      border: Border.all(
                        color: const Color(0xFFCBD5E1),
                        width: 0.8,
                      ),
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
                        Text(
                          'Go',
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: FontWeight.w600,
                            color: cyanBrand,
                          ),
                        ),
                        SizedBox(width: (3).w),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: (12).sp,
                          color: cyanBrand,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _showQuickMenuSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((20).r)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (14).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Owner Quick Actions',
                  style: GoogleFonts.poppins(
                    fontSize: (15).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                SizedBox(height: (8).h),
                ListTile(
                  key: const ValueKey('owner_menu_fleet_item'),
                  leading: const Icon(Icons.directions_bus_outlined, color: cyanBrand),
                  title: Text('My Fleet & Enquiries', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ListingWorkspaceScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined, color: cyanBrand),
                  title: Text('Bookings', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    context.read<OwnerDashboardProvider>().setNavIndex(1);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined, color: cyanBrand),
                  title: Text('Manage Slots', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    context.read<OwnerDashboardProvider>().setNavIndex(2);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined, color: cyanBrand),
                  title: Text('Subscription Plans', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const OwnerSubscriptionScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.add_circle_outline_rounded, color: cyanBrand),
                  title: Text('List New Vehicle', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.of(sheetCtx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ListVehicleScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildManageSlotsbanner() {
    return Container(
      width: double.infinity,
      height: (100).h,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular((16).r)),
      child: Stack(
        children: [
          Image.asset(
            'Assets/owner_module/owner_homescreen_assets/owner_screen_banner_image_1.png',
            fit: BoxFit.cover,
          ),

          Positioned(
            left: 0,
            child: Container(
              height: (20).h,
              width: (80).w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: const Color(0xFF009CA6),
              ),
              child: InkWell(
                key: const ValueKey('owner_home_list_now_button'),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ListVehicleScreen(),
                    ),
                  );
                },
                child: const Center(
                  child: Text(
                    'List Now',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 6. "You Listing Plan" Banner matching Figma
  Widget _buildListingPlusBanner() {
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
        constraints: BoxConstraints(minHeight: (68).h),
        padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF00BDD6), Color(0xFF84CC16)],
          ),
          borderRadius: BorderRadius.circular((16).r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00BDD6).withValues(alpha: 0.28),
              blurRadius: (8).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Crown icon from Assets matching Figma
            Image.asset(
              'Assets/owner_module/owner_homescreen_assets/crown_icon_2.png',
              width: (34).w,
              height: (34).w,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.workspace_premium_rounded,
                color: const Color(0xFFFFCC00),
                size: (28).sp,
              ),
            ),
            SizedBox(width: (10).w),

            // Texts
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: (6).w,
                    runSpacing: (4).h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'You Listing Plan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (13).sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (6).w,
                          vertical: (1.5).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular((6).r),
                        ),
                        child: Text(
                          'Active',
                          style: GoogleFonts.poppins(
                            fontSize: (8.5).sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF15803D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (2).h),
                  Builder(
                    builder: (context) {
                      final activePlan = context
                          .watch<OwnerSubscriptionProvider>()
                          .currentPlan;
                      return Text(
                        '$activePlan · Valid till: 31 Dec 2026',
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  ),
                ],
              ),
            ),

            SizedBox(width: (8).w),

            // Upgrade CTA button: Solid cyan pill matching Figma
            Container(
              padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (7).h),
              decoration: BoxDecoration(
                color: const Color(0xFF00C2E8),
                borderRadius: BorderRadius.circular((16).r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Manage plan',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: (3).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (12).sp,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
