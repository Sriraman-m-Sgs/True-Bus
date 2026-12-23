import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

export 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart'
    show BookingTripItem;

class MyEnquiryScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const MyEnquiryScreen({
    super.key,
    this.onBack,
  });

  @override
  State<MyEnquiryScreen> createState() => _MyEnquiryScreenState();
}

class _MyEnquiryScreenState extends State<MyEnquiryScreen> {
  // Brand & UI colors matching the mockup
  static const Color darkTextColor = Color(0xFF1E293B);
  static const Color bodyTextColor = Color(0xFF475569);
  static const Color mutedTextColor = Color(0xFF64748B);
  static const Color activeTabBg = Color(0xFF0D5C75);
  static const Color activeBubbleBg = Color(0xFF197791);
  static const Color viewDetailsCyan = Color(0xFF00BDD6);
  static const Color tripPillBg = Color(0xFFE6F8F5);
  static const Color tripPillText = Color(0xFF00A3B4);

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final enquiryProvider = context.watch<EnquiryProvider>();
    final filteredTrips = enquiryProvider.filteredTrips;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: (8).h),

                // Top Bar: Back Arrow + "My bookings"
                _buildTopAppBar(),

                SizedBox(height: (12).h),

                // Header Section: "My Bookings" title + "4 Trips" pill + subtitle
                _buildHeaderSection(),

                SizedBox(height: (14).h),

                // Filter Chips Row: All (4), Upcoming (3), Completed (1)
                _buildFilterChipsRow(),

                SizedBox(height: (14).h),

                // Booking List & Concierge Banner
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: (130).h),
                    children: [
                      ...filteredTrips.map((item) => _buildBookingCard(item)),

                      if (filteredTrips.isEmpty) _buildEmptyState(),

                      SizedBox(height: (6).h),

                      // 328 × 72 Hug Concierge Help Banner
                      _buildConciergeBanner(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Top App Bar matching mockup: Back icon + "My bookings"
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

  /// Header Section: "My Bookings" + "4 Trips" badge + subtitle
  Widget _buildHeaderSection() {
    final countAll = context.watch<EnquiryProvider>().countAll;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: (40).h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'My Bookings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (20).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: tripPillBg,
                  borderRadius: BorderRadius.circular((14).r),
                ),
                child: Text(
                  '$countAll Trips',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w700,
                    color: tripPillText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (4).h),
          Text(
            'Manage your scheduled & past journeys',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w400,
              color: mutedTextColor,
            ),
          ),
        ],
      ),
    );
  }

  /// Filter Chips Row: All 4, Upcoming 3, Completed 1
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
        ],
      ),
    );
  }

  /// Individual filter chip matching mockup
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
            color: isSelected ? activeTabBg : const Color(0xFFE2E8F0),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? activeTabBg.withValues(alpha: 0.25)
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
                color: isSelected ? activeBubbleBg : const Color(0xFFEEF2F6),
                borderRadius: BorderRadius.circular((12).r),
              ),
              child: Center(
                child: Text(
                  count.toString(),
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF475569),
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

  /// Booking Card matching mockup
  Widget _buildBookingCard(BookingTripItem item) {
    final bool isConfirmed = item.status == 'Confirmed';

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
            title: item.title,
            imageAsset: linkedVehicle?.primaryPhoto ?? item.imageAsset,
            travelDate: item.date,
            route: item.route,
            seatCapacity: item.seatCapacity,
            seatsBooked: item.seatsBooked,
            bookingStatus: item.status,
            vehicleFare: item.vehicleFare,
            taxesAndCharges: item.taxesAndCharges,
            totalPaid: item.totalPaid,
            paymentStatus: item.paymentStatus,
            paymentMode: item.paymentMode,
            transactionId: item.transactionId,
            tripPurpose: item.tripPurpose,
            vehicle: linkedVehicle,
            rating: item.rating,
            showDefaultBillingFallback: false,
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: navigateToDetails,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: (16).w, vertical: (7).h),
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
              offset: Offset(0, (2).h),
            ),
          ],
        ),
        child: Padding(
        padding: EdgeInsets.all((12).w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Vehicle Image with overlaid status badge
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 350 ? (116).w : (144).w,
              height: (165).h,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular((12).r),
                    child: CustomerVehicleModel.buildPhotoWidget(
                      item.vehicle?.primaryPhoto ?? item.imageAsset,
                      width: MediaQuery.sizeOf(context).width < 350
                          ? (116).w
                          : (145).w,
                      height: (165).h,
                      fit: BoxFit.cover,
                      errorBuilder: () => Container(
                        width: (100).w,
                        height: (115).h,
                        color: const Color(0xFFF1F5F9),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: viewDetailsCyan,
                          size: 36,
                        ),
                      ),
                    ),
                  ),

                  // Status badge pill overlaid on top-left of image
                  Positioned(
                    top: (8).h,
                    left: (8).w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (7).w,
                        vertical: (3).h,
                      ),
                      decoration: BoxDecoration(
                        color: isConfirmed
                            ? const Color(0xFFE6F9F0)
                            : const Color(0xFFE0F7FA),
                        borderRadius: BorderRadius.circular((10).r),
                        border: Border.all(
                          color: isConfirmed
                              ? const Color(0xFFB9F1D4)
                              : const Color(0xFFB2EBF2),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isConfirmed)
                            Container(
                              width: (6).w,
                              height: (6).w,
                              decoration: const BoxDecoration(
                                color: Color(0xFF00965C),
                                shape: BoxShape.circle,
                              ),
                            )
                          else
                            Icon(
                              Icons.check_circle_outline_rounded,
                              size: (11).sp,
                              color: const Color(0xFF00A3B4),
                            ),
                          SizedBox(width: (4).w),
                          Text(
                            item.status,
                            style: GoogleFonts.poppins(
                              fontSize: (9.5).sp,
                              fontWeight: FontWeight.w600,
                              color: isConfirmed
                                  ? const Color(0xFF007D56)
                                  : const Color(0xFF00A3B4),
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(width: (12).w),

            // Right Details Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title + Rating Badge Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: GoogleFonts.poppins(
                            fontSize: (15).sp,
                            fontWeight: FontWeight.w700,
                            color: darkTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (6).w,
                          vertical: (2.5).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular((6).r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Image.asset(
                              'Assets/traveller_module/my_enqury_Assets/star_icon_1 (1).png',
                              width: (11).w,
                              height: (11).w,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => Icon(
                                Icons.star_rounded,
                                size: (12).sp,
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                            SizedBox(width: (3).w),
                            Text(
                              item.rating.toStringAsFixed(1),
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w700,
                                color: darkTextColor,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: (13).h),

                  // Date Row: date_icon_1.png in teal + Date Text
                  Row(
                    children: [
                      Image.asset(
                        'Assets/traveller_module/my_enqury_Assets/date_icon_1.png',
                        width: (13).w,
                        height: (13).w,
                        fit: BoxFit.contain,
                        color: const Color(0xFF00A3B4),
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.calendar_today_outlined,
                          size: (13).sp,
                          color: const Color(0xFF00A3B4),
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Expanded(
                        child: Text(
                          item.date,
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: FontWeight.w400,
                            color: bodyTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: (13).h),

                  // Route Row: send_icon_1.png in teal + Route Text
                  Row(
                    children: [
                      Image.asset(
                        'Assets/traveller_module/my_enqury_Assets/share_icon_5.png',
                        width: (13).w,
                        height: (13).w,
                        fit: BoxFit.contain,
                        color: const Color(0xFF00A3B4),
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.alt_route_rounded,
                          size: (13).sp,
                          color: const Color(0xFF00A3B4),
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Expanded(
                        child: Text(
                          item.route,
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: FontWeight.w500,
                            color: bodyTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: (13).h),

                  // Seats Row: seat_icon_2.png in teal + Seat Text
                  Row(
                    children: [
                      Image.asset(
                        'Assets/traveller_module/my_enqury_Assets/seat_icon_2.png',
                        width: (13).w,
                        height: (13).w,
                        fit: BoxFit.contain,
                        color: const Color(0xFF00A3B4),
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person_outline_rounded,
                          size: (13).sp,
                          color: const Color(0xFF00A3B4),
                        ),
                      ),
                      SizedBox(width: (6).w),
                      Expanded(
                        child: Text(
                          item.seatCapacity,
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: FontWeight.w400,
                            color: bodyTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  if (item.tripPurpose != null &&
                      item.tripPurpose!.trim().isNotEmpty) ...[
                    SizedBox(height: (8).h),
                    Row(
                      children: [
                        Icon(
                          Icons.event_note_outlined,
                          size: (13).sp,
                          color: const Color(0xFF00A3B4),
                        ),
                        SizedBox(width: (6).w),
                        Expanded(
                          child: Text(
                            'Purpose: ${item.tripPurpose!.trim()}',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF0F766E),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],

                  SizedBox(height: (16).h),

                  // View Details -> Cyan Pill Button
                  Align(
                    alignment: Alignment.center,
                    child: GestureDetector(
                      onTap: navigateToDetails,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (15).w,
                          vertical: (11).h,
                        ),
                        decoration: BoxDecoration(
                          color: viewDetailsCyan,
                          borderRadius: BorderRadius.circular((19).r),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Details',
                                style: GoogleFonts.poppins(
                                  fontSize: (11.5).sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  height: 1.1,
                                ),
                              ),
                              SizedBox(width: (4).w),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: (14).sp,fontWeight:FontWeight.bold,
                                color: Colors.white,
                              ),
                            ],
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
    ),
  );
}

  /// 328 × 72 Hug Concierge Help Banner at the bottom of the list
  Widget _buildConciergeBanner() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
      padding: EdgeInsets.symmetric(
        horizontal: (12).w,
        vertical: (12).h,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(
          color: const Color(0xFFE0E7FF),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Support Icon Container
          Container(
            width: (42).w,
            height: (42).w,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3FF),
              borderRadius: BorderRadius.circular((10).r),
            ),
            padding: EdgeInsets.all((9).w),
            child: Image.asset(
              'Assets/traveller_module/my_enqury_Assets/support_icon_2.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.support_agent_rounded,
                color: Color(0xFF0D5C75),
                size: 20,
              ),
            ),
          ),

          SizedBox(width: (12).w),

          // Text Column: "Need help with a trip?" + "24/7 dedicated travel concierge"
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

          // "Chat" Button
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Opening 24/7 Travel Concierge Chat...',
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: const Color(0xFF00A3B4),
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (16).w,
                vertical: (7).h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: (4).r,
                    offset: Offset(0, (1).h),
                  ),
                ],
              ),
              child: Text(
                'Chat',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D5C75),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Empty state when filter has no items
  Widget _buildEmptyState() {
    final selectedTab = context.watch<EnquiryProvider>().selectedTab;
    return Container(
      padding: EdgeInsets.symmetric(vertical: (40).h, horizontal: (24).w),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: (48).sp,
            color: const Color(0xFFCBD5E1),
          ),
          SizedBox(height: (12).h),
          Text(
            'No bookings found in "$selectedTab"',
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
