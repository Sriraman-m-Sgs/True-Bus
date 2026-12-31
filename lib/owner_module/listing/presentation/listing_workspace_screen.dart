import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

class ListingWorkspaceScreen extends StatefulWidget {
  const ListingWorkspaceScreen({super.key});

  @override
  State<ListingWorkspaceScreen> createState() => _ListingWorkspaceScreenState();
}

class _ListingWorkspaceScreenState extends State<ListingWorkspaceScreen>
    with WidgetsBindingObserver, RouteAware {
  static const Color cyanBrand = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFB3EF04);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color mutedTextColor = Color(0xFF757575);
  static const Color cardBg = Color(0xFFF8F9FA);
  ModalRoute<void>? _subscribedRoute;
  bool _wasInBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshWorkspaceFleet();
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

  Future<void> _refreshWorkspaceFleet() async {
    if (!mounted) return;
    final listingProvider = context.read<OwnerVehicleListingProvider>();
    final dashboardProvider = context.read<OwnerDashboardProvider>();
    await Future.wait<void>([
      listingProvider.refreshMyBuses(),
      dashboardProvider.loadOwnerBookings(
        statusFilter: '0',
        forceRefresh: true,
      ),
    ]);
  }

  Future<void> _handlePullToRefresh() async {
    final provider = context.read<OwnerVehicleListingProvider>();
    final dashboardProvider = context.read<OwnerDashboardProvider>();
    final bool hadBuses = provider.myBuses.isNotEmpty;
    final bool hadBookings = dashboardProvider.dashboardPendingBookings.isNotEmpty;
    final busesFuture = provider.refreshMyBuses();
    final bookingsFuture = dashboardProvider.loadOwnerBookings(
      statusFilter: '0',
      forceRefresh: true,
    );
    final bool busesSuccess = await busesFuture;
    await bookingsFuture;
    final bool bookingsSuccess = dashboardProvider.ownerBookingsError == null;
    if (!mounted) return;
    if (!busesSuccess && hadBuses && provider.myBusesError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.myBusesError!)),
      );
      return;
    }
    if (!bookingsSuccess &&
        hadBookings &&
        dashboardProvider.ownerBookingsError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(dashboardProvider.ownerBookingsError!)),
      );
    }
  }

  Future<void> _pushAndRefreshWhenUnobserved(Route<void> route) async {
    final navigator = Navigator.of(context);
    final bool hasRouteObserver =
        navigator.widget.observers.contains(appRouteObserver);
    await navigator.push(route);
    if (!hasRouteObserver && mounted) {
      await _refreshWorkspaceFleet();
    }
  }

  @override
  void didPopNext() {
    _refreshWorkspaceFleet();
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
      _refreshWorkspaceFleet();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _openAddBusFlow() async {
    final provider = context.read<OwnerVehicleListingProvider>();
    provider.resetListingForm();
    await _pushAndRefreshWhenUnobserved(
      MaterialPageRoute<void>(
        builder: (_) => const ListVehicleScreen(),
      ),
    );
  }

  Future<void> _openBusDetails(BusSummaryItem bus) async {
    await _pushAndRefreshWhenUnobserved(
      MaterialPageRoute<void>(
        builder: (_) => VehicleDetailsScreen(
          busId: bus.id,
          vehicle: bus.toCustomerVehicleModel(),
          isOwnerView: true,
        ),
      ),
    );
  }

  Future<void> _openBusEdit(BusSummaryItem bus) async {
    final provider = context.read<OwnerVehicleListingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final loaded = await provider.prepareEditForBus(bus.id);
    if (!mounted) return;
    if (!loaded) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.busDetailError ?? 'Unable to load bus details for editing.',
          ),
          backgroundColor: FormValidationHelper.errorBorderColor,
        ),
      );
      return;
    }
    await _pushAndRefreshWhenUnobserved(
      MaterialPageRoute<void>(
        builder: (_) => const ListVehicleScreen(),
      ),
    );
  }

  Future<void> _openBookingDetails(OwnerBookingItem booking) async {
    final bookingId = booking.id.trim();
    if (bookingId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Booking details unavailable right now.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await _pushAndRefreshWhenUnobserved(
      MaterialPageRoute<void>(
        builder: (_) => OwnerBookingDetailsScreen(
          bookingId: bookingId,
          initialBooking: booking,
          useRemoteApiDetail: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: ScreenUtil.maxContentWidth,
            ),
            child: RefreshIndicator(
              key: const ValueKey('owner_workspace_refresh_indicator'),
              color: cyanBrand,
              onRefresh: _handlePullToRefresh,
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                    horizontal: (16).w,
                    vertical: (12).h,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0.0, constraints.maxHeight - (24).h),
                    ),
                    child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Owner Header with Back Action & Subscription Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (Navigator.canPop(context))
                          Padding(
                            padding: EdgeInsets.only(right: (6).w),
                            child: GestureDetector(
                              key: const ValueKey('workspace_back_button'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => Navigator.of(context).maybePop(),
                              child: Padding(
                                padding: EdgeInsets.all((4).w),
                                child: Icon(
                                  Icons.arrow_back_rounded,
                                  size: (22).sp,
                                  color: darkTextColor,
                                ),
                              ),
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Owner Dashboard',
                                style: GoogleFonts.poppins(
                                  fontSize: (20).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                              Text(
                                'Manage listed vehicles & customer enquiries',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (11.5).sp,
                                  color: mutedTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: (8).w),
                  Flexible(
                    child: Builder(
                      builder: (context) {
                        String activePlan =
                            OwnerSubscriptionProvider.unavailablePlanLabel;
                        try {
                          activePlan = context
                              .watch<OwnerSubscriptionProvider>()
                              .currentPlan;
                        } on ProviderNotFoundException {
                          activePlan =
                              OwnerSubscriptionProvider.unavailablePlanLabel;
                        }
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const OwnerSubscriptionScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (10).w,
                              vertical: (4).h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F7FA),
                              borderRadius: BorderRadius.circular((12).r),
                              border: Border.all(
                                color: cyanBrand.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              activePlan,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                fontWeight: FontWeight.w700,
                                color: cyanBrand,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              SizedBox(height: (16).h),

              // Metric Summary Row (4 stats cards)
              _buildMetricSummaryRow(),

              SizedBox(height: (18).h),

              // Floating Gradient Button: "+ Add New Vehicle"
              GestureDetector(
                key: const ValueKey('workspace_add_vehicle_button'),
                onTap: _openAddBusFlow,
                child: Container(
                  height: (48).h,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [cyanBrand, limeBrand],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular((16).r),
                    boxShadow: [
                      BoxShadow(
                        color: cyanBrand.withValues(alpha: 0.30),
                        blurRadius: (12).r,
                        offset: Offset(0, (4).h),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: (12).w),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add_circle_outline_rounded,
                            color: Color(0xFF0D0E12),
                            size: 20,
                          ),
                          SizedBox(width: (8).w),
                          Flexible(
                            child: Text(
                              '+ Add New Vehicle',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (14.5).sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0D0E12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: (24).h),

              // Section A: Incoming Enquiries
              Text(
                'Incoming Enquiries',
                style: GoogleFonts.poppins(
                  fontSize: (16).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
              SizedBox(height: (10).h),
              _buildIncomingEnquiriesList(),

              SizedBox(height: (24).h),

              // Section B: My Vehicles (API 2516)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'My Registered Fleet',
                      style: GoogleFonts.poppins(
                        fontSize: (16).sp,
                        fontWeight: FontWeight.w700,
                        color: darkTextColor,
                      ),
                    ),
                  ),
                  GestureDetector(
                    key: const ValueKey('owner_buses_refresh_button'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      context.read<OwnerVehicleListingProvider>().fetchMyBuses(
                            forceRefresh: true,
                          );
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: (6).w,
                        vertical: (2).h,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.refresh_rounded,
                            size: (16).sp,
                            color: cyanBrand,
                          ),
                          SizedBox(width: (4).w),
                          Text(
                            'Refresh',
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
              SizedBox(height: (10).h),
              _buildOwnerVehiclesList(),
              ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricSummaryRow() {
    final provider = context.watch<OwnerVehicleListingProvider>();
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final buses = provider.myBuses;
    final bool fleetUnavailable =
        provider.myBusesError != null && !provider.hasLoadedMyBuses;
    final int totalCount =
        provider.myBusesCount > 0 ? provider.myBusesCount : buses.length;
    final bool hasVerificationFlags =
        buses.isEmpty || buses.any((b) => b.hasExplicitVerificationStatus);
    final int approvedCount = buses
        .where(
          (b) =>
              b.isVerified == true ||
              b.verificationStatus.toLowerCase().contains('verified'),
        )
        .length;
    final int underReviewCount =
        (totalCount - approvedCount) < 0 ? 0 : (totalCount - approvedCount);

    final bool enquiriesUnavailable = dashboardProvider.ownerBookingsError != null &&
        !dashboardProvider.hasLoadedOwnerBookings;
    final String totalText = fleetUnavailable ? '—' : '$totalCount';
    final String approvedText =
        (fleetUnavailable || !hasVerificationFlags) ? '—' : '$approvedCount';
    final String underReviewText =
        (fleetUnavailable || !hasVerificationFlags) ? '—' : '$underReviewCount';
    final String enquiriesText = enquiriesUnavailable
        ? '—'
        : '${dashboardProvider.ownerBookingCounts.pending}';

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Total Listed',
            totalText,
            cyanBrand,
            Icons.directions_bus_rounded,
            cardKey: const ValueKey('workspace_metric_total_listed'),
          ),
        ),
        SizedBox(width: (8).w),
        Expanded(
          child: _buildStatCard(
            'Approved',
            approvedText,
            const Color(0xFF2E7D32),
            Icons.check_circle_rounded,
            cardKey: const ValueKey('workspace_metric_approved'),
          ),
        ),
        SizedBox(width: (8).w),
        Expanded(
          child: _buildStatCard(
            'Under Review',
            underReviewText,
            const Color(0xFFEF6C00),
            Icons.hourglass_top_rounded,
            cardKey: const ValueKey('workspace_metric_under_review'),
          ),
        ),
        SizedBox(width: (8).w),
        Expanded(
          child: _buildStatCard(
            'New Enquiries',
            enquiriesText,
            const Color(0xFF0288D1),
            Icons.mark_email_unread_rounded,
            cardKey: const ValueKey('workspace_metric_new_enquiries'),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String count,
    Color color,
    IconData icon, {
    Key? cardKey,
  }) {
    return Container(
      key: cardKey,
      padding: EdgeInsets.symmetric(vertical: (12).h, horizontal: (8).w),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular((14).r),
        border: Border.all(color: const Color(0xFFE2E4E8)),
      ),
      child: Column(
        children: [
          Icon(icon, size: (18).sp, color: color),
          SizedBox(height: (6).h),
          Text(
            count,
            style: GoogleFonts.poppins(
              fontSize: (16).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (9.5).sp,
              fontWeight: FontWeight.w500,
              color: mutedTextColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildIncomingEnquiriesList() {
    final dashboardProvider = context.watch<OwnerDashboardProvider>();
    final bookings = dashboardProvider.dashboardPendingBookings;

    if (dashboardProvider.isOwnerBookingsLoading && bookings.isEmpty) {
      return Container(
        key: const ValueKey('owner_workspace_enquiries_loading'),
        padding: EdgeInsets.all((16).w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(Icons.sync_rounded, size: (18).sp, color: cyanBrand),
            SizedBox(width: (10).w),
            Expanded(
              child: Text(
                'Loading incoming enquiries...',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: mutedTextColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (dashboardProvider.ownerBookingsError != null && bookings.isEmpty) {
      return Container(
        key: const ValueKey('owner_workspace_enquiries_error_card'),
        padding: EdgeInsets.all((14).w),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: (20).sp,
              color: FormValidationHelper.errorBorderColor,
            ),
            SizedBox(width: (10).w),
            Expanded(
              child: Text(
                dashboardProvider.ownerBookingsError!,
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  color: const Color(0xFF991B1B),
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('owner_workspace_enquiries_retry_button'),
              onPressed: () {
                context.read<OwnerDashboardProvider>().loadOwnerBookings(
                      statusFilter: '0',
                      forceRefresh: true,
                    );
              },
              child: Text(
                'Retry',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w700,
                  color: cyanBrand,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (bookings.isEmpty) {
      return Container(
        key: const ValueKey('owner_workspace_enquiries_empty_state'),
        padding: EdgeInsets.all((16).w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular((14).r),
        ),
        child: Center(
          child: Text(
            'No pending enquiries from customers yet.',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: mutedTextColor,
            ),
          ),
        ),
      );
    }

    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final double scaledBase = (182).h;
    final double minCardHeight = scaledBase < 182.0 ? 182.0 : scaledBase;
    final double cardHeight =
        minCardHeight + (textScale > 1.0 ? (textScale - 1.0) * 210.0 : 0.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dashboardProvider.ownerBookingsError != null) ...[
          Container(
            margin: EdgeInsets.only(bottom: (10).h),
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular((10).r),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    dashboardProvider.ownerBookingsError!,
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      color: const Color(0xFF991B1B),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('owner_workspace_enquiries_retry_button'),
                  onPressed: () {
                    context.read<OwnerDashboardProvider>().loadOwnerBookings(
                          statusFilter: '0',
                          forceRefresh: true,
                        );
                  },
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: FontWeight.w700,
                      color: cyanBrand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: bookings.length,
            separatorBuilder: (context, index) => SizedBox(width: (12).w),
            itemBuilder: (context, index) {
              final booking = bookings[index];
              final customerName = booking.customerName.trim().isNotEmpty
                  ? booking.customerName.trim()
                  : 'Customer';
              final routeText = booking.formattedRoute.trim().isNotEmpty
                  ? booking.formattedRoute.trim()
                  : 'Route unavailable';
              final dateRange = booking.formattedDateRange.trim();
              final tripType = booking.resolvedTripTypeLabel.trim();
              final dateLine = dateRange.isNotEmpty
                  ? (tripType.isNotEmpty ? '$dateRange ($tripType)' : dateRange)
                  : (tripType.isNotEmpty ? tripType : 'Date unavailable');
              final vehicleName = booking.busName.trim();
              final statusLabel = booking.resolvedStatusLabel.trim().isNotEmpty
                  ? booking.resolvedStatusLabel.trim()
                  : 'Pending';

              return Container(
                key: ValueKey('owner_workspace_enquiry_card_${booking.id}'),
                width: (264).w,
                padding: EdgeInsets.all((12).w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((16).r),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: (8).r,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (13).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                            ),
                            if (booking.passengers != null) ...[
                              SizedBox(width: (6).w),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: (6).w,
                                  vertical: (2).h,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE1F5FE),
                                  borderRadius: BorderRadius.circular((6).r),
                                ),
                                child: Text(
                                  '${booking.passengers} Pass.',
                                  style: GoogleFonts.poppins(
                                    fontSize: (10).sp,
                                    color: const Color(0xFF0288D1),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: (4).h),
                        Text(
                          'Route: $routeText',
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            color: mutedTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Date: $dateLine',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            fontWeight: FontWeight.w500,
                            color: cyanBrand,
                          ),
                        ),
                        if (vehicleName.isNotEmpty)
                          Text(
                            'Vehicle: $vehicleName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              color: mutedTextColor,
                            ),
                          ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              color: const Color(0xFFEF6C00),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: (6).w),
                        GestureDetector(
                          key: ValueKey('workspace_respond_booking_${booking.id}'),
                          onTap: () => _openBookingDetails(booking),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (12).w,
                              vertical: (5).h,
                            ),
                            decoration: BoxDecoration(
                              color: cyanBrand,
                              borderRadius: BorderRadius.circular((10).r),
                            ),
                            child: Text(
                              'Respond',
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerVehiclesList() {
    final provider = context.watch<OwnerVehicleListingProvider>();
    final buses = provider.myBuses;

    if (provider.isMyBusesLoading && buses.isEmpty) {
      return Container(
        key: const ValueKey('owner_buses_loading'),
        padding: EdgeInsets.all((16).w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(Icons.sync_rounded, size: (18).sp, color: cyanBrand),
            SizedBox(width: (10).w),
            Expanded(
              child: Text(
                'Loading your registered buses...',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: mutedTextColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (provider.myBusesError != null && buses.isEmpty) {
      return Container(
        key: const ValueKey('owner_buses_error_card'),
        padding: EdgeInsets.all((14).w),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular((14).r),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: (20).sp,
              color: FormValidationHelper.errorBorderColor,
            ),
            SizedBox(width: (10).w),
            Expanded(
              child: Text(
                provider.myBusesError!,
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  color: const Color(0xFF991B1B),
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('owner_buses_retry_button'),
              onPressed: () {
                context.read<OwnerVehicleListingProvider>().fetchMyBuses(
                      forceRefresh: true,
                    );
              },
              child: Text(
                'Retry',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w700,
                  color: cyanBrand,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (buses.isEmpty) {
      return Container(
        key: const ValueKey('owner_buses_empty_state'),
        padding: EdgeInsets.all((18).w),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular((14).r),
        ),
        child: Center(
          child: Text(
            'No vehicles listed yet. Tap "+ Add New Vehicle" above.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: mutedTextColor,
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (provider.myBusesError != null) ...[
          Container(
            margin: EdgeInsets.only(bottom: (10).h),
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular((10).r),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    provider.myBusesError!,
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      color: const Color(0xFF991B1B),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('owner_buses_retry_button'),
                  onPressed: () {
                    context.read<OwnerVehicleListingProvider>().fetchMyBuses(
                          forceRefresh: true,
                        );
                  },
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      fontWeight: FontWeight.w700,
                      color: cyanBrand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: buses.length,
          separatorBuilder: (context, index) => SizedBox(height: (12).h),
          itemBuilder: (context, index) {
            final bus = buses[index];
            final isVerified = bus.isVerified == true ||
                bus.verificationStatus.toLowerCase().contains('verified');
            final isRejected =
                bus.verificationStatus.toLowerCase().contains('reject');
            final Color badgeBgColor = isVerified
                ? const Color(0xFFE8F5E9)
                : (isRejected
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFFFF3E0));
            final Color badgeTextColor = isVerified
                ? const Color(0xFF2E7D32)
                : (isRejected
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFEF6C00));
            final String verificationBadge = bus.verificationStatus.isNotEmpty
                ? bus.verificationStatus
                : (bus.isVerified == true
                    ? 'Verified Documents'
                    : (bus.isVerified == false ? 'Verification Pending' : ''));
            final String statusLabel = bus.resolvedStatusLabel;
            final bool isUnderMaintenance = bus.isUnderMaintenance;
            final bool isTogglingStatus =
                provider.isStatusToggleInProgress(bus.id);
            final bool isDeletingBus = provider.isDeleteInProgress(bus.id);
            final Color statusBadgeBg = bus.isPaused
                ? const Color(0xFFFEF3C7)
                : (isUnderMaintenance
                    ? const Color(0xFFF1F5F9)
                    : const Color(0xFFE0F7FA));
            final Color statusBadgeFg = bus.isPaused
                ? const Color(0xFFB45309)
                : (isUnderMaintenance ? const Color(0xFF475569) : cyanBrand);

            return GestureDetector(
              key: ValueKey('owner_bus_card_${bus.id}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _openBusDetails(bus),
              child: Container(
                padding: EdgeInsets.all((12).w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((16).r),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(
                  key: ValueKey('owner_bus_card_row_${bus.id}'),
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left section: slightly taller vehicle image with rounded corners
                    ClipRRect(
                      borderRadius: BorderRadius.circular((10).r),
                      child: Container(
                        key: ValueKey('owner_bus_image_${bus.id}'),
                        width: (76).w,
                        height: (102).w,
                        color: cardBg,
                        child: bus.coverPhotoUrl.isNotEmpty
                            ? CustomerVehicleModel.buildPhotoWidget(
                                bus.coverPhotoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: () => Icon(
                                  Icons.directions_bus_rounded,
                                  color: cyanBrand,
                                  size: (28).sp,
                                ),
                              )
                            : Icon(
                                Icons.directions_bus_rounded,
                                color: cyanBrand,
                                size: (28).sp,
                              ),
                      ),
                    ),
                    SizedBox(width: (10).w),
                    // Middle section: stacked info with verification badge directly below title
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bus.busName.isNotEmpty
                                ? bus.busName
                                : bus.busNumber,
                            key: ValueKey('owner_bus_title_${bus.id}'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),
                          if (verificationBadge.isNotEmpty) ...[
                            SizedBox(height: (4).h),
                            Container(
                              key: ValueKey(
                                'owner_bus_verification_badge_${bus.id}',
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: (8).w,
                                vertical: (3).h,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBgColor,
                                borderRadius: BorderRadius.circular((6).r),
                              ),
                              child: Text(
                                verificationBadge,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (10).sp,
                                  fontWeight: FontWeight.w600,
                                  color: badgeTextColor,
                                ),
                              ),
                            ),
                          ],
                          if (bus.seats != null || bus.city.isNotEmpty) ...[
                            SizedBox(height: (5).h),
                            Text(
                              [
                                if (bus.seats != null) '${bus.seats} Seater',
                                if (bus.city.isNotEmpty) bus.city,
                              ].join(' · '),
                              key: ValueKey('owner_bus_specs_${bus.id}'),
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                color: mutedTextColor,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (bus.busName.isNotEmpty &&
                              bus.busNumber.isNotEmpty) ...[
                            SizedBox(height: (2).h),
                            Text(
                              bus.busNumber,
                              key: ValueKey('owner_bus_reg_${bus.id}'),
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                color: mutedTextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (bus.hasBackendBookingCounts) ...[
                            SizedBox(height: (4).h),
                            Text(
                              'Bookings: ${bus.bookingsTotal} · Pending: ${bus.bookingsPending}',
                              key: ValueKey('owner_bus_bookings_${bus.id}'),
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0369A1),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (statusLabel.isNotEmpty) ...[
                            SizedBox(height: (6).h),
                            Container(
                              key: ValueKey('owner_bus_status_badge_${bus.id}'),
                              padding: EdgeInsets.symmetric(
                                horizontal: (8).w,
                                vertical: (2.5).h,
                              ),
                              decoration: BoxDecoration(
                                color: statusBadgeBg,
                                borderRadius: BorderRadius.circular((6).r),
                              ),
                              child: Text(
                                statusLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (10).sp,
                                  fontWeight: FontWeight.w600,
                                  color: statusBadgeFg,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(width: (6).w),
                    // Right section: vertically centered action column (More, Calendar, Pause/Activate)
                    Column(
                      key: ValueKey('owner_bus_actions_${bus.id}'),
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Three-dot overflow menu -> Edit Vehicle / Delete Vehicle
                        PopupMenuButton<String>(
                          key: ValueKey('workspace_more_button_${bus.id}'),
                          enabled: !isDeletingBus && !isTogglingStatus,
                          padding: EdgeInsets.zero,
                          tooltip: 'More options',
                          color: Colors.white,
                          surfaceTintColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular((12).r),
                          ),
                          onSelected: (value) {
                            if (value == 'edit') {
                              _openBusEdit(bus);
                            } else if (value == 'delete') {
                              _showDeleteBusConfirmationDialog(bus);
                            }
                          },
                          itemBuilder: (menuCtx) => [
                            PopupMenuItem<String>(
                              key: ValueKey('workspace_menu_edit_${bus.id}'),
                              value: 'edit',
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: (18).sp,
                                    color: cyanBrand,
                                  ),
                                  SizedBox(width: (8).w),
                                  Flexible(
                                    child: Text(
                                      'Edit Vehicle',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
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
                            PopupMenuItem<String>(
                              key: ValueKey('workspace_menu_delete_${bus.id}'),
                              value: 'delete',
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: (18).sp,
                                    color: FormValidationHelper.errorBorderColor,
                                  ),
                                  SizedBox(width: (8).w),
                                  Flexible(
                                    child: Text(
                                      'Delete Vehicle',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: (12.5).sp,
                                        fontWeight: FontWeight.w500,
                                        color:
                                            FormValidationHelper.errorBorderColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          child: SizedBox(
                            width: (38).w,
                            height: (32).w,
                            child: Center(
                              child: Icon(
                                Icons.more_vert_rounded,
                                color: cyanBrand,
                                size: (20).sp,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: (4).h),
                        // Manage Slots shortcut
                        IconButton(
                          key: ValueKey('workspace_slots_button_${bus.id}'),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(
                            minWidth: (38).w,
                            minHeight: (34).w,
                          ),
                          style: IconButton.styleFrom(
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: Icon(
                            Icons.calendar_month_outlined,
                            color: cyanBrand,
                            size: (20).sp,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => OwnerManageSlotsScreen(
                                  initialVehicleId: bus.id,
                                ),
                              ),
                            );
                          },
                        ),
                        // Pause / Activate toggle via API 2517 (omitted for Under Maintenance)
                        if (!isUnderMaintenance) ...[
                          SizedBox(height: (4).h),
                          IconButton(
                            key: ValueKey('workspace_toggle_status_${bus.id}'),
                            padding: EdgeInsets.zero,
                            constraints: BoxConstraints(
                              minWidth: (38).w,
                              minHeight: (34).w,
                            ),
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: isTogglingStatus
                                ? SizedBox(
                                    key: ValueKey(
                                      'workspace_toggle_loading_${bus.id}',
                                    ),
                                    width: (18).w,
                                    height: (18).w,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: cyanBrand,
                                    ),
                                  )
                                : Icon(
                                    bus.isPaused
                                        ? Icons.play_circle_filled_rounded
                                        : Icons.pause_circle_filled_rounded,
                                    size: (22).sp,
                                    color:
                                        bus.isPaused ? Colors.orange : cyanBrand,
                                  ),
                            onPressed: isTogglingStatus
                                ? null
                                : () async {
                                    final messenger =
                                        ScaffoldMessenger.of(context);
                                    final outcome = await context
                                        .read<OwnerVehicleListingProvider>()
                                        .toggleOwnerBusStatus(bus);
                                    if (!mounted) return;
                                    messenger.hideCurrentSnackBar();
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(outcome.message),
                                        backgroundColor: outcome.success
                                            ? const Color(0xFF059669)
                                            : FormValidationHelper
                                                .errorBorderColor,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showDeleteBusConfirmationDialog(BusSummaryItem bus) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _DeleteVehicleConfirmationDialog(
        bus: bus,
        hostContext: context,
      ),
    );
  }
}

class _DeleteVehicleConfirmationDialog extends StatefulWidget {
  final BusSummaryItem bus;
  final BuildContext hostContext;

  const _DeleteVehicleConfirmationDialog({
    required this.bus,
    required this.hostContext,
  });

  @override
  State<_DeleteVehicleConfirmationDialog> createState() =>
      _DeleteVehicleConfirmationDialogState();
}

class _DeleteVehicleConfirmationDialogState
    extends State<_DeleteVehicleConfirmationDialog> {
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color mutedTextColor = Color(0xFF757575);

  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _confirmDelete() async {
    if (_isDeleting) return;
    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    final listingProvider =
        widget.hostContext.read<OwnerVehicleListingProvider>();
    final messenger = ScaffoldMessenger.maybeOf(widget.hostContext);
    final dialogNavigator = Navigator.of(context);

    final outcome = await listingProvider.deleteOwnerBus(widget.bus);
    if (!mounted) return;

    if (outcome.success) {
      dialogNavigator.pop();
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(outcome.message),
          backgroundColor: const Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (outcome.unauthorized) {
      dialogNavigator.pop();
      return;
    }

    setState(() {
      _isDeleting = false;
      _errorMessage = outcome.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vehicleName = widget.bus.busName.trim().isNotEmpty
        ? widget.bus.busName.trim()
        : (widget.bus.busNumber.trim().isNotEmpty
            ? widget.bus.busNumber.trim()
            : 'this vehicle');
    final reg = widget.bus.busNumber.trim();
    final vehicleDisplay = (reg.isNotEmpty && reg != vehicleName)
        ? '$vehicleName ($reg)'
        : vehicleName;

    return PopScope(
      canPop: !_isDeleting,
      child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular((20).r),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380.0),
          child: SingleChildScrollView(
            padding: EdgeInsets.all((20).w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all((8).w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: FormValidationHelper.errorBorderColor,
                        size: (22).sp,
                      ),
                    ),
                    SizedBox(width: (10).w),
                    Expanded(
                      child: Text(
                        'Delete Vehicle?',
                        style: GoogleFonts.poppins(
                          fontSize: (16).sp,
                          fontWeight: FontWeight.w700,
                          color: darkTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (12).h),
                Text(
                  'Are you sure you want to delete $vehicleDisplay? This vehicle will be removed from your registered fleet.',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: mutedTextColor,
                    height: 1.45,
                  ),
                ),
                if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                  SizedBox(height: (12).h),
                  Container(
                    key: const ValueKey('delete_bus_error_message'),
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: (10).w,
                      vertical: (8).h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular((10).r),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
                SizedBox(height: (18).h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('delete_bus_cancel_button'),
                        onPressed: _isDeleting
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: darkTextColor,
                          side: const BorderSide(color: Color(0xFFCBD5E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular((12).r),
                          ),
                          padding: EdgeInsets.symmetric(vertical: (11).h),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.poppins(
                            fontSize: (13).sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: (10).w),
                    Expanded(
                      child: ElevatedButton(
                        key: const ValueKey('delete_bus_confirm_button'),
                        onPressed: _isDeleting ? null : _confirmDelete,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              FormValidationHelper.errorBorderColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular((12).r),
                          ),
                          padding: EdgeInsets.symmetric(vertical: (11).h),
                        ),
                        child: _isDeleting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      key: ValueKey(
                                        'delete_bus_loading_indicator',
                                      ),
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: (6).w),
                                  Flexible(
                                    child: Text(
                                      'Deleting...',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: (12.5).sp,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                'Delete',
                                style: GoogleFonts.poppins(
                                  fontSize: (13).sp,
                                  fontWeight: FontWeight.w600,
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
