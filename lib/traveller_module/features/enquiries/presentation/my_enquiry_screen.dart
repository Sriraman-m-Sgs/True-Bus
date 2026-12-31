import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

export 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart'
    show BookingTripItem;

class MyEnquiryScreen extends StatefulWidget {
  static const String routeName = '/customer_my_bookings';
  final VoidCallback? onBack;

  const MyEnquiryScreen({
    super.key,
    this.onBack,
  });

  @override
  State<MyEnquiryScreen> createState() => _MyEnquiryScreenState();
}

class _MyEnquiryScreenState extends State<MyEnquiryScreen> {
  static const Color darkTextColor = BookingWebsiteTheme.darkTeal;
  static const Color mutedTextColor = BookingWebsiteTheme.mutedText;
  static const Color activeTabBg = BookingWebsiteTheme.darkTeal;
  static const Color activeBubbleBg = BookingWebsiteTheme.tealAccent;
  static const Color viewDetailsCyan = BookingWebsiteTheme.tealAccent;
  EnquiryProvider? _enquiryProvider;

  @override
  void initState() {
    super.initState();
    try {
      _enquiryProvider = context.read<EnquiryProvider>();
      if (widget.onBack == null) {
        _enquiryProvider?.setStandaloneMyBookingsMounted(true);
      }
    } catch (_) {}
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitialBookings());
  }

  @override
  void dispose() {
    if (widget.onBack == null) {
      _enquiryProvider?.setStandaloneMyBookingsMounted(false);
    }
    super.dispose();
  }

  Future<void> _loadInitialBookings() async {
    if (!mounted) return;
    final bool hasSession = await BookingProvider.hasAuthenticatedSession();
    if (!mounted || !hasSession) return;
    await context.read<EnquiryProvider>().fetchMyBookings();
  }

  void _onBrowseVehiclesPressed() {
    if (widget.onBack != null) {
      try {
        context.read<TravellerHomeProvider>().setNavIndex(2);
        return;
      } catch (_) {}
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const VehicleCatalogScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final enquiryProvider = context.watch<EnquiryProvider>();
    final filteredTrips = enquiryProvider.filteredTrips;
    final bool isLoading = enquiryProvider.isLoadingBookings;
    final String? errorMsg = enquiryProvider.bookingsError;
    final bool isRemote = enquiryProvider.hasLoadedRemoteBookings;

    return Scaffold(
      backgroundColor: BookingWebsiteTheme.scaffoldBg(context),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: (6).h),

                // Top Bar: Back Arrow + "My bookings"
                _buildTopAppBar(),

                SizedBox(height: (8).h),

                // Filter Chips Row + Summary + Booking List inside RefreshIndicator
                Expanded(
                  child: isLoading && filteredTrips.isEmpty
                      ? const Center(
                          key: ValueKey('my_bookings_loading_indicator'),
                          child: CircularProgressIndicator(
                            color: BookingWebsiteTheme.darkTeal,
                          ),
                        )
                      : RefreshIndicator(
                          key: const ValueKey('my_bookings_refresh_indicator'),
                          color: BookingWebsiteTheme.darkTeal,
                          onRefresh: () => context
                              .read<EnquiryProvider>()
                              .fetchMyBookings(forceRefresh: true),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: EdgeInsets.only(bottom: (130).h),
                            children: [
                              // Website Dark Teal Gradient Summary Header
                              _buildWebsiteHeaderBanner(),

                              SizedBox(height: (12).h),

                              // Filter Chips Row: All, Upcoming, Completed
                              _buildFilterChipsRow(),

                              SizedBox(height: (12).h),

                              if (errorMsg != null &&
                                  errorMsg.isNotEmpty &&
                                  filteredTrips.isEmpty)
                                _buildErrorState(errorMsg)
                              else if (filteredTrips.isEmpty && !isLoading)
                                _buildEmptyState(isRemote: isRemote)
                              else
                                _buildResponsiveCardsSection(filteredTrips),

                              SizedBox(height: (8).h),

                              // Concierge Help Banner
                              _buildConciergeBanner(),
                            ],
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

  Widget _buildResponsiveCardsSection(List<BookingTripItem> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return Column(
            children: items.map(_buildBookingCard).toList(growable: false),
          );
        }

        // Two-column responsive grid on tablet/landscape matching website screenshot
        final List<Widget> rows = <Widget>[];
        for (int i = 0; i < items.length; i += 2) {
          final leftItem = items[i];
          final rightItem = i + 1 < items.length ? items[i + 1] : null;
          rows.add(
            Padding(
              padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (6).h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildBookingCard(leftItem, horizontalMargin: 0),
                  ),
                  SizedBox(width: (12).w),
                  Expanded(
                    child: rightItem != null
                        ? _buildBookingCard(rightItem, horizontalMargin: 0)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        }
        return Column(children: rows);
      },
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      key: const ValueKey('my_bookings_error_state'),
      margin: EdgeInsets.symmetric(horizontal: (16).w, vertical: (16).h),
      padding: EdgeInsets.all((18).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: (36).sp,
            color: const Color(0xFFDC2626),
          ),
          SizedBox(height: (8).h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (13).sp,
              fontWeight: FontWeight.w500,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (12).h),
          ElevatedButton(
            key: const ValueKey('my_bookings_retry_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: BookingWebsiteTheme.darkTeal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular((10).r),
              ),
            ),
            onPressed: () => context
                .read<EnquiryProvider>()
                .fetchMyBookings(forceRefresh: true),
            child: Text(
              'Retry',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Top App Bar: Back icon + "My bookings"
  Widget _buildTopAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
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
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_back,
                color: darkTextColor,
                size: (22).sp,
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Text(
            'My bookings',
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

  /// Dark Teal Gradient Summary Header matching website screenshot
  Widget _buildWebsiteHeaderBanner() {
    final countAll = context.watch<EnquiryProvider>().countAll;
    return Container(
      key: const ValueKey('my_bookings_header_card'),
      margin: EdgeInsets.symmetric(horizontal: (16).w, vertical: (4).h),
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular((18).r),
        gradient: const LinearGradient(
          colors: [
            BookingWebsiteTheme.darkTeal,
            BookingWebsiteTheme.tealAccent,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: BookingWebsiteTheme.darkTeal.withValues(alpha: 0.16),
            blurRadius: (12).r,
            offset: Offset(0, (4).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  'My Bookings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (20).sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              SizedBox(width: (6).w),
              Text(
                '($countAll)',
                style: GoogleFonts.poppins(
                  fontSize: (18).sp,
                  fontWeight: FontWeight.w700,
                  color: BookingWebsiteTheme.limeCta,
                ),
              ),
            ],
          ),
          SizedBox(height: (6).h),
          Text(
            'Track your trips: Request → Owner Approval → 20% Advance Payment → Confirmed.',
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.4,
            ),
          ),
          SizedBox(height: (12).h),
          SizedBox(
            height: (40).h,
            child: ElevatedButton.icon(
              key: const ValueKey('my_bookings_browse_vehicles_button'),
              style: ElevatedButton.styleFrom(
                backgroundColor: BookingWebsiteTheme.limeCta,
                foregroundColor: BookingWebsiteTheme.darkTeal,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: (14).w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: _onBrowseVehiclesPressed,
              icon: Icon(
                Icons.directions_bus_outlined,
                size: (17).sp,
                color: BookingWebsiteTheme.darkTeal,
              ),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Browse Vehicles',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w700,
                    color: BookingWebsiteTheme.darkTeal,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Filter Chips Row: All, Upcoming, Completed, Cancelled
  Widget _buildFilterChipsRow() {
    final enquiryProvider = context.watch<EnquiryProvider>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Row(
        children: [
          _buildFilterChip(
            label: 'All',
            count: enquiryProvider.countAll,
          ),
          SizedBox(width: (10).w),
          _buildFilterChip(
            label: 'Upcoming',
            count: enquiryProvider.countUpcoming,
          ),
          SizedBox(width: (10).w),
          _buildFilterChip(
            label: 'Completed',
            count: enquiryProvider.countCompleted,
          ),
          SizedBox(width: (10).w),
          _buildFilterChip(
            label: 'Cancelled',
            count: enquiryProvider.countCancelled,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required int count,
  }) {
    final enquiryProvider = context.watch<EnquiryProvider>();
    final bool isSelected = enquiryProvider.selectedTab == label;

    return GestureDetector(
      key: ValueKey('filter_chip_$label'),
      onTap: () {
        context.read<EnquiryProvider>().setSelectedTab(label);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.only(
          left: (14).w,
          right: (8).w,
          top: (6).h,
          bottom: (6).h,
        ),
        decoration: BoxDecoration(
          color: isSelected ? activeTabBg : Colors.white,
          borderRadius: BorderRadius.circular((22).r),
          border: Border.all(
            color: isSelected ? activeTabBg : BookingWebsiteTheme.cardBorder,
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? activeTabBg.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.02),
              blurRadius: (6).r,
              offset: Offset(0, (2).h),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : darkTextColor,
              ),
            ),
            SizedBox(width: (8).w),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: (7).w,
                vertical: (2).h,
              ),
              constraints: BoxConstraints(
                minWidth: (20).w,
                minHeight: (20).h,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeBubbleBg
                    : BookingWebsiteTheme.tealSummaryTile,
                borderRadius: BorderRadius.circular((12).r),
              ),
              child: Center(
                child: Text(
                  count.toString(),
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : darkTextColor,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Resolves the 3 website progress stages strictly from actual backend
  /// status & payment fields without inventing transitions.
  ({bool isRejected, int activeStep}) _resolveProgressState(
    BookingTripItem item,
  ) {
    final statusCode = (item.bookingStatusCode ?? '').trim();
    final statusLower = item.status.trim().toLowerCase();
    final payLower = (item.paymentStatus ?? '').trim().toLowerCase();

    final bool isRejectedOrCancelled = statusCode == '4' ||
        statusCode == '5' ||
        statusLower == 'rejected' ||
        statusLower == 'cancelled';
    if (isRejectedOrCancelled) {
      return (isRejected: true, activeStep: 0);
    }

    final bool isPaidAdvance = payLower == 'paid' ||
        payLower == 'advance_paid' ||
        payLower == '20% paid' ||
        payLower == 'partial' ||
        payLower == 'partially paid' ||
        ((statusCode == '3' ||
                statusCode == '6' ||
                statusLower == 'confirmed' ||
                statusLower == 'completed') &&
            payLower != 'unpaid');
    if (isPaidAdvance) {
      return (isRejected: false, activeStep: 3);
    }

    final bool isAccepted = statusCode == '2' ||
        statusCode == '3' ||
        statusCode == '6' ||
        statusLower == 'accepted' ||
        statusLower == 'confirmed' ||
        statusLower == 'completed';
    if (isAccepted) {
      return (isRejected: false, activeStep: 2);
    }

    return (isRejected: false, activeStep: 1);
  }

  Widget _buildStatusBadge(BookingTripItem item) {
    final statusCode = (item.bookingStatusCode ?? '').trim();
    final statusLower = item.status.trim().toLowerCase();

    final Color bg;
    final Color border;
    final Color textColor;

    if (statusCode == '4' ||
        statusCode == '5' ||
        statusLower == 'rejected' ||
        statusLower == 'cancelled') {
      bg = const Color(0xFFFEE2E2);
      border = const Color(0xFFFECACA);
      textColor = const Color(0xFFB91C1C);
    } else if (statusCode == '2' ||
        statusCode == '3' ||
        statusCode == '6' ||
        statusLower == 'accepted' ||
        statusLower == 'confirmed' ||
        statusLower == 'completed') {
      bg = BookingWebsiteTheme.completedPillBg;
      border = BookingWebsiteTheme.completedPillBorder;
      textColor = BookingWebsiteTheme.completedText;
    } else {
      bg = const Color(0xFFFEF3C7);
      border = const Color(0xFFFDE68A);
      textColor = const Color(0xFF92400E);
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (4).h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: border),
      ),
      child: Text(
        item.status,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(
          fontSize: (10.5).sp,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildBookingProgressRow(BookingTripItem item) {
    final state = _resolveProgressState(item);
    return Row(
      children: [
        Expanded(
          child: _buildProgressPill(
            label: '1. Requested',
            isCurrent: !state.isRejected && state.activeStep == 1,
            isCompleted: !state.isRejected && state.activeStep > 1,
          ),
        ),
        SizedBox(width: (6).w),
        Expanded(
          child: _buildProgressPill(
            label: '2. Accepted',
            isCurrent: !state.isRejected && state.activeStep == 2,
            isCompleted: !state.isRejected && state.activeStep > 2,
          ),
        ),
        SizedBox(width: (6).w),
        Expanded(
          child: _buildProgressPill(
            label: '3. 20% Paid',
            isCurrent: !state.isRejected && state.activeStep == 3,
            isCompleted: false,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressPill({
    required String label,
    required bool isCurrent,
    required bool isCompleted,
  }) {
    final Color bg;
    final Color border;
    final Color textColor;
    if (isCurrent) {
      bg = BookingWebsiteTheme.limeCta;
      border = BookingWebsiteTheme.limeCta;
      textColor = BookingWebsiteTheme.darkTeal;
    } else if (isCompleted) {
      bg = BookingWebsiteTheme.completedPillBg;
      border = BookingWebsiteTheme.completedPillBorder;
      textColor = BookingWebsiteTheme.completedText;
    } else {
      bg = const Color(0xFFF1F5F9);
      border = const Color(0xFFE2E8F0);
      textColor = mutedTextColor;
    }

    return Container(
      height: (30).h,
      padding: EdgeInsets.symmetric(horizontal: (6).w),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular((8).r),
        border: Border.all(color: border),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  /// Website-aligned Booking Card displaying actual API/EnquiryProvider data
  Widget _buildBookingCard(
    BookingTripItem item, {
    double horizontalMargin = 16,
  }) {
    void navigateToDetails() {
      CustomerVehicleModel? linkedVehicle = item.vehicle;
      if (linkedVehicle == null &&
          item.vehicleId != null &&
          item.vehicleId!.trim().isNotEmpty) {
        try {
          linkedVehicle = Provider.of<TravellerHomeProvider>(
            context,
            listen: false,
          ).findVehicleById(item.vehicleId);
        } on ProviderNotFoundException {
          linkedVehicle = null;
        }
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BookingDetailsScreen(
            bookingId: item.id,
            bookingCode: item.bookingCode,
            title: item.title,
            busNumber: item.busNumber,
            imageAsset: linkedVehicle?.primaryPhoto ?? item.imageAsset,
            travelDate: item.date,
            route: item.route,
            seatCapacity: item.seatCapacity,
            seatsBooked: item.seatsBooked,
            bookingStatus: item.status,
            vehicleFare: item.vehicleFare,
            taxesAndCharges: item.taxesAndCharges,
            totalPaid: item.totalPaid,
            advanceAmount: item.advanceAmount,
            balanceAmount: item.balanceAmount,
            paymentStatus: item.paymentStatus,
            paymentMode: item.paymentMode,
            transactionId: item.transactionId,
            tripPurpose: item.tripPurpose,
            vehicle: linkedVehicle,
            cancellation: item.cancellation,
            rating: item.rating,
            useRemoteApiDetail: item.isRemote,
            showDefaultBillingFallback: false,
          ),
        ),
      );
    }

    final String? refText = (item.bookingCode ?? '').trim().isNotEmpty
        ? ((item.busNumber ?? '').trim().isNotEmpty
            ? '${item.bookingCode!} · ${item.busNumber!}'
            : item.bookingCode!)
        : null;
    final String passengerSummary = (item.seatsBooked ?? '').trim().isNotEmpty
        ? ((item.approxKm ?? '').trim().isNotEmpty
            ? '${item.seatsBooked!} · ${item.approxKm!} km'
            : item.seatsBooked!)
        : ((item.approxKm ?? '').trim().isNotEmpty
            ? '${item.seatCapacity} · ${item.approxKm!} km'
            : item.seatCapacity);
    final bool hasOwnerContact = (item.ownerName ?? '').trim().isNotEmpty ||
        (item.ownerMobile ?? '').trim().isNotEmpty;
    final bool hasFareSummary = (item.totalPaid ?? '').trim().isNotEmpty ||
        (item.advanceAmount ?? '').trim().isNotEmpty ||
        (item.balanceAmount ?? '').trim().isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: navigateToDetails,
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: horizontalMargin.w,
          vertical: (7).h,
        ),
        padding: EdgeInsets.all((14).w),
        decoration: BookingWebsiteTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Image + Ref/Route/Title + Status Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular((12).r),
                  child: SizedBox(
                    width: (62).w,
                    height: (54).h,
                    child: CustomerVehicleModel.buildPhotoWidget(
                      item.vehicle?.primaryPhoto ?? item.imageAsset,
                      width: (62).w,
                      height: (54).h,
                      fit: BoxFit.cover,
                      errorBuilder: () => Container(
                        color: BookingWebsiteTheme.tealSummaryTile,
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: viewDetailsCyan,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: (10).w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (refText != null) ...[
                        Text(
                          refText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            fontWeight: FontWeight.w700,
                            color: viewDetailsCyan,
                          ),
                        ),
                        SizedBox(height: (1).h),
                      ],
                      Text(
                        item.route,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w700,
                          color: darkTextColor,
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: (2).h),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w500,
                          color: mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: (6).w),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: (108).w),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _buildStatusBadge(item),
                  ),
                ),
              ],
            ),

            SizedBox(height: (12).h),

            // Progress Pills: 1. Requested -> 2. Accepted -> 3. 20% Paid
            _buildBookingProgressRow(item),

            SizedBox(height: (12).h),

            // Trip & Optional Owner Contact Grid
            Container(
              width: double.infinity,
              padding: EdgeInsets.all((12).w),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.tealSummaryTile,
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildInfoPair(
                          label: 'Dates',
                          value: item.date,
                        ),
                      ),
                      SizedBox(width: (10).w),
                      Expanded(
                        child: _buildInfoPair(
                          label: (item.approxKm ?? '').trim().isNotEmpty
                              ? 'Passengers / KM'
                              : 'Passengers',
                          value: passengerSummary,
                        ),
                      ),
                    ],
                  ),
                  if (hasOwnerContact) ...[
                    SizedBox(height: (10).h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildInfoPair(
                            label: 'Owner',
                            value: (item.ownerName ?? '').trim().isNotEmpty
                                ? item.ownerName!.trim()
                                : '-',
                          ),
                        ),
                        SizedBox(width: (10).w),
                        Expanded(
                          child: _buildInfoPair(
                            label: 'Contact',
                            value: (item.ownerMobile ?? '').trim().isNotEmpty
                                ? item.ownerMobile!.trim()
                                : '-',
                          ),
                        ),
                      ],
                    ),
                  ],
                  if ((item.tripPurpose ?? '').trim().isNotEmpty) ...[
                    SizedBox(height: (8).h),
                    Text(
                      'Purpose: ${item.tripPurpose!.trim()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w600,
                        color: viewDetailsCyan,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (hasFareSummary) ...[
              SizedBox(height: (10).h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all((12).w),
                decoration: BoxDecoration(
                  color: BookingWebsiteTheme.tealSummaryTile,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(color: BookingWebsiteTheme.cardBorder),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildFareColumn(
                            label: 'Est. Total',
                            value: (item.totalPaid ?? '').trim().isNotEmpty
                                ? item.totalPaid!.trim()
                                : '-',
                            valueColor: darkTextColor,
                          ),
                        ),
                        Expanded(
                          child: _buildFareColumn(
                            label: '20% Advance',
                            value: (item.advanceAmount ?? '').trim().isNotEmpty
                                ? item.advanceAmount!.trim()
                                : '-',
                            valueColor: viewDetailsCyan,
                          ),
                        ),
                        Expanded(
                          child: _buildFareColumn(
                            label: 'Balance (80%)',
                            value: (item.balanceAmount ?? '').trim().isNotEmpty
                                ? item.balanceAmount!.trim()
                                : '-',
                            valueColor: darkTextColor,
                          ),
                        ),
                      ],
                    ),
                    if ((item.paymentStatus ?? '').trim().isNotEmpty) ...[
                      SizedBox(height: (6).h),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Payment: ${item.paymentStatus!.trim()}',
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            fontWeight: FontWeight.w600,
                            color: mutedTextColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],

            SizedBox(height: (12).h),

            // View Details CTA (No fake Cancel button since backend Cancel API is not yet available)
            SizedBox(
              width: double.infinity,
              height: (42).h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: BookingWebsiteTheme.darkTeal,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: navigateToDetails,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Details',
                        style: GoogleFonts.poppins(
                          fontSize: (12.5).sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: (15).sp,
                        color: BookingWebsiteTheme.limeCta,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoPair({
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: (10).sp,
            fontWeight: FontWeight.w500,
            color: mutedTextColor,
          ),
        ),
        SizedBox(height: (2).h),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: (11.5).sp,
            fontWeight: FontWeight.w700,
            color: darkTextColor,
            height: 1.25,
          ),
        ),
      ],
    );
  }

  Widget _buildFareColumn({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontSize: (10).sp,
            fontWeight: FontWeight.w500,
            color: mutedTextColor,
          ),
        ),
        SizedBox(height: (2).h),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  /// Concierge Help Banner at the bottom of the list
  Widget _buildConciergeBanner() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
      padding: EdgeInsets.symmetric(
        horizontal: (12).w,
        vertical: (12).h,
      ),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: (42).w,
            height: (42).w,
            decoration: BoxDecoration(
              color: BookingWebsiteTheme.tealSummaryTile,
              borderRadius: BorderRadius.circular((10).r),
            ),
            padding: EdgeInsets.all((9).w),
            child: Image.asset(
              'Assets/traveller_module/my_enqury_Assets/support_icon_2.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.support_agent_rounded,
                color: BookingWebsiteTheme.darkTeal,
                size: 20,
              ),
            ),
          ),
          SizedBox(width: (12).w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Need help with a trip?',
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (2).h),
                Text(
                  '24/7 dedicated travel concierge',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w400,
                    color: mutedTextColor,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: (8).w),
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Opening 24/7 Travel Concierge Chat...',
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: viewDetailsCyan,
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (16).w,
                vertical: (7).h,
              ),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.limeCta,
                borderRadius: BorderRadius.circular((10).r),
              ),
              child: Text(
                'Chat',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w700,
                  color: BookingWebsiteTheme.darkTeal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Empty state when filter has no items
  Widget _buildEmptyState({bool isRemote = false}) {
    final selectedTab = context.watch<EnquiryProvider>().selectedTab;
    final String emptyMessage = switch (selectedTab) {
      'All' => isRemote ? 'No bookings yet' : 'No bookings found in "All"',
      'Upcoming' => 'No upcoming bookings found',
      'Completed' => 'No completed bookings found',
      'Cancelled' => 'No cancelled bookings found',
      _ => 'No bookings found in "$selectedTab"',
    };
    return Container(
      key: const ValueKey('my_bookings_empty_state'),
      padding: EdgeInsets.symmetric(vertical: (40).h, horizontal: (24).w),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: (48).sp,
            color: const Color(0xFF94A3B8),
          ),
          SizedBox(height: (12).h),
          Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w600,
              color: mutedTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
