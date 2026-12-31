import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/profile/presentation/owner_profile_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Owner Home Screen matching Figma "onwer home ..." reference design (Frame)
class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen>
    with WidgetsBindingObserver, RouteAware {
  // Brand colors
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkText = Color(0xFF1E293B);
  static const Color subText = Color(0xFF64748B);
  ModalRoute<void>? _subscribedRoute;
  bool _wasInBackground = false;
  int _lastObservedNavIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshOwnerHomeData();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!identical(_subscribedRoute, route)) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      if (route != null) {
        appRouteObserver.subscribe(this, route);
      }
    }
  }

  Future<void> _refreshOwnerHomeData() async {
    if (!mounted) return;
    Future<void> refreshBuses() async {
      try {
        await context.read<OwnerVehicleListingProvider>().refreshMyBuses();
      } catch (_) {}
    }

    Future<void> refreshBookings() async {
      try {
        await context.read<OwnerDashboardProvider>().loadOwnerBookings(
              statusFilter: '0',
              forceRefresh: true,
            );
      } catch (_) {}
    }

    await Future.wait([refreshBuses(), refreshBookings()]);
  }

  Future<void> _handleHomePullToRefresh() async {
    OwnerVehicleListingProvider? listingProvider;
    OwnerDashboardProvider? dashboardProvider;
    try {
      listingProvider = context.read<OwnerVehicleListingProvider>();
    } catch (_) {}
    try {
      dashboardProvider = context.read<OwnerDashboardProvider>();
    } catch (_) {}

    final bool hadBuses = listingProvider?.myBuses.isNotEmpty ?? false;
    bool busesOk = true;
    await Future.wait([
      if (listingProvider != null)
        listingProvider.refreshMyBuses().then((v) => busesOk = v),
      if (dashboardProvider != null)
        dashboardProvider.loadOwnerBookings(
          statusFilter: '0',
          forceRefresh: true,
        ),
    ]);
    if (!mounted) return;
    if (!busesOk && hadBuses && listingProvider?.myBusesError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(listingProvider!.myBusesError!)),
      );
    }
  }

  void _pushRouteAndRefreshOnReturn(Route<void> route) {
    final navigator = Navigator.of(context);
    final bool hasRouteObserver =
        navigator.widget.observers.contains(appRouteObserver);
    final Future<void> pushed = navigator.push(route);
    if (!hasRouteObserver) {
      pushed.then((_) => _refreshOwnerHomeData());
    }
  }

  @override
  void didPopNext() {
    _refreshOwnerHomeData();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasInBackground = true;
    } else if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent == false) return;
      if (context.read<OwnerDashboardProvider>().currentNavIndex != 0) return;
      _refreshOwnerHomeData();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final currentNavIndex = dashboardProvider.currentNavIndex;
    if (_lastObservedNavIndex != currentNavIndex) {
      _lastObservedNavIndex = currentNavIndex;
      if (currentNavIndex == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _refreshOwnerHomeData();
        });
      }
    }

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
                  _pushRouteAndRefreshOnReturn(
                    MaterialPageRoute<void>(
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
            : RefreshIndicator(
                key: const ValueKey('owner_home_refresh_indicator'),
                color: cyanBrand,
                onRefresh: _handleHomePullToRefresh,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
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
                                _buildIncomingEnquiriesSection(),
                                SizedBox(height: (28).h),

                                // 4. Real Confirmed Trips from API 2522
                                _buildConfirmedTripsSection(),
                                SizedBox(height: (28).h),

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

            // Content: 4 Metric Tiles backed strictly by API 2516 & API 2522
            Padding(
              padding: EdgeInsets.all((12).w),
              child: Builder(
                builder: (context) {
                  final dashboardProvider =
                      context.watch<OwnerDashboardProvider>();
                  final listingProvider =
                      context.watch<OwnerVehicleListingProvider>();
                  final counts = dashboardProvider.ownerBookingCounts;
                  final buses = listingProvider.myBuses;
                  final totalCount = listingProvider.myBusesCount > 0
                      ? listingProvider.myBusesCount
                      : buses.length;
                  final activeCount = buses
                      .where(
                        (b) =>
                            b.status == '1' ||
                            b.resolvedStatusLabel.toLowerCase() == 'active',
                      )
                      .length;

                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey('owner_metric_new_enquiries'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                dashboardProvider.openBookingsWithFilter('1');
                              },
                              child: _buildMetricTile(
                                title: 'New Enquiries',
                                value: '${counts.pending}',
                                badgeText: 'PENDING',
                                badgeColor: const Color(0xFFFEF3C7),
                                badgeTextColor: const Color(0xFFB45309),
                                assetsanime:
                                    'Assets/owner_module/owner_homescreen_assets/animate_icon_1.png',
                                icon: Icons.mark_email_unread_outlined,
                                iconColor: const Color(0xFFD97706),
                                iconBgColor: const Color(0xFFFEF3C7),
                              ),
                            ),
                          ),
                          SizedBox(width: (10).w),
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey(
                                'owner_metric_upcoming_trips',
                              ),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                dashboardProvider.openBookingsWithFilter('3');
                              },
                              child: _buildMetricTile(
                                title: 'Confirmed Trips',
                                value: '${counts.confirmed}',
                                badgeText: 'CONFIRMED',
                                badgeColor: const Color(0xFFDCFCE7),
                                badgeTextColor: const Color(0xFF15803D),
                                assetsanime:
                                    'Assets/owner_module/owner_homescreen_assets/animate_icon_2.png',
                                assetPath:
                                    'Assets/traveller_module/my_enqury_Assets/time_icon_1.png',
                                icon: Icons.event_available_outlined,
                                iconColor: const Color(0xFF10B981),
                                iconBgColor: const Color(0xFFDCFCE7),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: (10).h),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey(
                                'owner_metric_active_vehicles',
                              ),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _pushRouteAndRefreshOnReturn(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const ListingWorkspaceScreen(),
                                  ),
                                );
                              },
                              child: _buildMetricTile(
                                title: 'Active Vehicles',
                                value: '$activeCount',
                                badgeText: '$activeCount/$totalCount ACTIVE',
                                badgeColor: const Color(0xFFE0F2FE),
                                badgeTextColor: const Color(0xFF0369A1),
                                assetsanime:
                                    'Assets/owner_module/owner_homescreen_assets/animate_icon_3.png',
                                assetPath:
                                    'Assets/traveller_module/home_assets/main_van_icon.png',
                                icon: Icons.directions_bus_outlined,
                                iconColor: const Color(0xFF0284C7),
                                iconBgColor: const Color(0xFFE0F2FE),
                              ),
                            ),
                          ),
                          SizedBox(width: (10).w),
                          Expanded(
                            child: GestureDetector(
                              key: const ValueKey(
                                'owner_metric_total_bookings',
                              ),
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                dashboardProvider.openBookingsWithFilter('0');
                              },
                              child: _buildMetricTile(
                                title: 'Total Bookings',
                                value: '${counts.all}',
                                badgeText: 'ALL REQUESTS',
                                badgeColor: const Color(0xFFE0F7FA),
                                badgeTextColor: const Color(0xFF0E7490),
                                assetsanime:
                                    'Assets/owner_module/owner_homescreen_assets/animate_icon_4.png',
                                icon: Icons.receipt_long_outlined,
                                iconColor: const Color(0xFF0097A7),
                                iconBgColor: const Color(0xFFE0F7FA),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: (5).h),
                    ],
                  );
                },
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

  /// 3. Real Incoming Enquiries Section powered by API 2522 (Pending requests)
  Widget _buildIncomingEnquiriesSection() {
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final pendingBookings = dashboardProvider.dashboardPendingBookings;
    final pendingCount = dashboardProvider.ownerBookingCounts.pending;

    return Column(
      key: const ValueKey('owner_home_incoming_enquiries_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: (8).w,
                runSpacing: (4).h,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Incoming Enquiries',
                    style: GoogleFonts.poppins(
                      fontSize: (16).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                  Container(
                    key: const ValueKey('owner_home_pending_count_badge'),
                    padding: EdgeInsets.symmetric(
                      horizontal: (8).w,
                      vertical: (2).h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular((12).r),
                    ),
                    child: Text(
                      '$pendingCount Pending',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const ValueKey('owner_home_view_all_enquiries'),
              onPressed: () {
                dashboardProvider.openBookingsWithFilter('1');
              },
              child: Text(
                'View All',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w600,
                  color: BookingWebsiteTheme.tealAccent,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: (10).h),
        if (dashboardProvider.isOwnerBookingsLoading && pendingBookings.isEmpty)
          Container(
            key: const ValueKey('owner_home_enquiries_loading'),
            width: double.infinity,
            padding: EdgeInsets.all((24).w),
            decoration: BookingWebsiteTheme.cardDecoration(),
            child: const Center(
              child: CircularProgressIndicator(
                color: BookingWebsiteTheme.tealAccent,
              ),
            ),
          )
        else if (dashboardProvider.ownerBookingsError != null &&
            pendingBookings.isEmpty)
          Container(
            key: const ValueKey('owner_home_enquiries_error'),
            width: double.infinity,
            padding: EdgeInsets.all((16).w),
            decoration: BookingWebsiteTheme.cardDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: (32).sp,
                  color: const Color(0xFFB91C1C),
                ),
                SizedBox(height: (8).h),
                Text(
                  dashboardProvider.ownerBookingsError!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                ),
                SizedBox(height: (10).h),
                ElevatedButton(
                  key: const ValueKey('owner_home_enquiries_retry_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BookingWebsiteTheme.limeCta,
                    foregroundColor: BookingWebsiteTheme.darkTeal,
                    elevation: 0,
                  ),
                  onPressed: _refreshOwnerHomeData,
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          )
        else if (pendingBookings.isEmpty)
          Container(
            key: const ValueKey('owner_home_enquiries_empty'),
            width: double.infinity,
            padding: EdgeInsets.all((18).w),
            decoration: BookingWebsiteTheme.cardDecoration(),
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: (34).sp,
                  color: BookingWebsiteTheme.tealAccent,
                ),
                SizedBox(height: (8).h),
                Text(
                  'No pending enquiries',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                SizedBox(height: (4).h),
                Text(
                  'New customer booking requests awaiting your review will appear here.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    color: subText,
                  ),
                ),
                SizedBox(height: (10).h),
                OutlinedButton(
                  onPressed: () {
                    dashboardProvider.openBookingsWithFilter('0');
                  },
                  child: Text(
                    'View Booking Requests',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          for (int i = 0; i < pendingBookings.length; i++) ...[
            if (i > 0) SizedBox(height: (12).h),
            _buildPendingEnquiryCard(pendingBookings[i]),
          ],
        ],
      ],
    );
  }

  Widget _buildPendingEnquiryCard(OwnerBookingItem booking) {
    final String routeText = booking.formattedRoute;
    final String datesText = booking.formattedDateRange;
    final String passengerText =
        (booking.passengers != null && booking.passengers! > 0)
            ? '${booking.passengers} Passengers'
            : '';

    return Container(
      key: ValueKey('owner_home_enquiry_card_${booking.id}'),
      padding: EdgeInsets.all((14).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: (8).w,
            runSpacing: (6).h,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_note_rounded,
                    color: BookingWebsiteTheme.tealAccent,
                    size: (17).sp,
                  ),
                  SizedBox(width: (6).w),
                  Text(
                    booking.displayBookingRef.isNotEmpty
                        ? booking.displayBookingRef
                        : 'Booking #${booking.id}',
                    style: GoogleFonts.poppins(
                      fontSize: (13).sp,
                      fontWeight: FontWeight.w700,
                      color: BookingWebsiteTheme.tealAccent,
                    ),
                  ),
                ],
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (9).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  booking.resolvedStatusLabel.isNotEmpty
                      ? booking.resolvedStatusLabel
                      : 'Pending',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (68).w,
                height: (56).h,
                decoration: BoxDecoration(
                  color: BookingWebsiteTheme.tealSummaryTile,
                  borderRadius: BorderRadius.circular((10).r),
                  border: Border.all(color: BookingWebsiteTheme.cardBorder),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular((9).r),
                  child: booking.busPhotoUrl.isNotEmpty
                      ? CustomerVehicleModel.buildPhotoWidget(
                          booking.busPhotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: () => Icon(
                            Icons.directions_bus_rounded,
                            color: BookingWebsiteTheme.tealAccent,
                            size: (26).sp,
                          ),
                        )
                      : Icon(
                          Icons.directions_bus_rounded,
                          color: BookingWebsiteTheme.tealAccent,
                          size: (26).sp,
                        ),
                ),
              ),
              SizedBox(width: (12).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (booking.customerName.isNotEmpty)
                      Text(
                        booking.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                    if (routeText.isNotEmpty) ...[
                      SizedBox(height: (2).h),
                      Text(
                        routeText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (12.5).sp,
                          fontWeight: FontWeight.w600,
                          color: BookingWebsiteTheme.darkTeal,
                        ),
                      ),
                    ],
                    if (booking.busName.isNotEmpty) ...[
                      SizedBox(height: (4).h),
                      Text(
                        booking.busNumber.isNotEmpty
                            ? '${booking.busName} · ${booking.busNumber}'
                            : booking.busName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (11).sp,
                          fontWeight: FontWeight.w500,
                          color: subText,
                        ),
                      ),
                    ],
                    if (datesText.isNotEmpty) ...[
                      SizedBox(height: (3).h),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: (12).sp,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                          SizedBox(width: (5).w),
                          Expanded(
                            child: Text(
                              booking.pickupTime.isNotEmpty
                                  ? '$datesText · ${booking.pickupTime}'
                                  : datesText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                color: subText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (passengerText.isNotEmpty) ...[
                      SizedBox(height: (3).h),
                      Row(
                        children: [
                          Icon(
                            Icons.groups_outlined,
                            size: (13).sp,
                            color: BookingWebsiteTheme.tealAccent,
                          ),
                          SizedBox(width: (5).w),
                          Expanded(
                            child: Text(
                              passengerText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                color: subText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (14).h),
          SizedBox(
            width: double.infinity,
            height: (40).h,
            child: ElevatedButton(
              key: ValueKey('owner_home_review_now_${booking.id}'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BookingWebsiteTheme.limeCta,
                foregroundColor: BookingWebsiteTheme.darkTeal,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: booking.id.trim().isEmpty
                  ? null
                  : () {
                      _pushRouteAndRefreshOnReturn(
                        MaterialPageRoute<void>(
                          builder: (context) => OwnerBookingDetailsScreen(
                            bookingId: booking.id,
                            initialBooking: booking,
                            useRemoteApiDetail: true,
                          ),
                        ),
                      );
                    },
              child: Text(
                'Review Now',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Real Confirmed Trips Section powered by API 2522
  Widget _buildConfirmedTripsSection() {
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final confirmedBookings = dashboardProvider.dashboardConfirmedBookings;

    return Column(
      key: const ValueKey('owner_home_confirmed_trips_section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirmed Trips',
          style: GoogleFonts.poppins(
            fontSize: (16).sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        SizedBox(height: (10).h),
        if (confirmedBookings.isEmpty)
          Container(
            key: const ValueKey('owner_home_confirmed_empty'),
            width: double.infinity,
            padding: EdgeInsets.all((16).w),
            decoration: BookingWebsiteTheme.cardDecoration(),
            child: Text(
              'No confirmed trips scheduled right now.',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: subText,
              ),
            ),
          )
        else
          _buildConfirmedTripCard(confirmedBookings.first),
      ],
    );
  }

  Widget _buildConfirmedTripCard(OwnerBookingItem trip) {
    final String passengerText =
        (trip.passengers != null && trip.passengers! > 0)
            ? '${trip.passengers} Passengers'
            : '';

    return Container(
      key: ValueKey('owner_home_confirmed_card_${trip.id}'),
      padding: EdgeInsets.all((14).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: (8).w,
            runSpacing: (6).h,
            children: [
              Text(
                trip.displayBookingRef.isNotEmpty
                    ? trip.displayBookingRef
                    : 'Confirmed Trip',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w700,
                  color: BookingWebsiteTheme.tealAccent,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (8).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: BookingWebsiteTheme.completedPillBg,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: BookingWebsiteTheme.completedPillBorder,
                  ),
                ),
                child: Text(
                  trip.resolvedStatusLabel.isNotEmpty
                      ? trip.resolvedStatusLabel
                      : 'Confirmed',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w700,
                    color: BookingWebsiteTheme.completedText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),
          if (trip.formattedRoute.isNotEmpty)
            Text(
              trip.formattedRoute,
              style: GoogleFonts.poppins(
                fontSize: (14).sp,
                fontWeight: FontWeight.w700,
                color: darkText,
              ),
            ),
          if (trip.customerName.isNotEmpty || trip.busName.isNotEmpty) ...[
            SizedBox(height: (4).h),
            Text(
              [
                if (trip.customerName.isNotEmpty) trip.customerName,
                if (trip.busName.isNotEmpty) trip.busName,
                if (passengerText.isNotEmpty) passengerText,
              ].join(' · '),
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: subText,
              ),
            ),
          ],
          if (trip.formattedDateRange.isNotEmpty) ...[
            SizedBox(height: (4).h),
            Text(
              trip.formattedDateRange,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: subText,
              ),
            ),
          ],
          SizedBox(height: (12).h),
          SizedBox(
            width: double.infinity,
            height: (38).h,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: BookingWebsiteTheme.darkTeal,
                side: const BorderSide(color: BookingWebsiteTheme.tealAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: trip.id.trim().isEmpty
                  ? null
                  : () {
                      _pushRouteAndRefreshOnReturn(
                        MaterialPageRoute<void>(
                          builder: (context) => OwnerBookingDetailsScreen(
                            bookingId: trip.id,
                            initialBooking: trip,
                            useRemoteApiDetail: true,
                          ),
                        ),
                      );
                    },
              child: Text(
                'View Details',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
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
                    _pushRouteAndRefreshOnReturn(
                      MaterialPageRoute<void>(
                        builder: (_) => const ListingWorkspaceScreen(),
                      ),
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
                    _pushRouteAndRefreshOnReturn(
                      MaterialPageRoute<void>(
                        builder: (_) => const ListVehicleScreen(),
                      ),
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
                  _pushRouteAndRefreshOnReturn(
                    MaterialPageRoute<void>(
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
              child: Builder(
                builder: (context) {
                  final subProvider =
                      context.watch<OwnerSubscriptionProvider>();
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: (6).w,
                        runSpacing: (4).h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            subProvider.currentPlan,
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
                              color: subProvider.isSubscriptionConfigured
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular((6).r),
                            ),
                            child: Text(
                              subProvider.statusLabel,
                              style: GoogleFonts.poppins(
                                fontSize: (8.5).sp,
                                fontWeight: FontWeight.w700,
                                color: subProvider.isSubscriptionConfigured
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: (2).h),
                      Text(
                        subProvider.validitySummary,
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF1E293B).withValues(alpha: 0.85),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                },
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
