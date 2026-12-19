import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Screen representing "Android Large - 32" (Confirmed / Upcoming Trip Details)
/// Navigated to when tapping "View Details" on the Confirmed / Upcoming Trip card.
class OwnerConfirmedTripDetailsScreen extends StatelessWidget {
  const OwnerConfirmedTripDetailsScreen({super.key});

  static const Color darkText = Color(0xFF1E293B);
  static const Color subText = Color(0xFF64748B);
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color greenBrand = Color(0xFF059669);
  static const Color greenBadgeBg = Color(0xFFD1FAE5);

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final double bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: Theme.of(context).colorScheme.onSurface, size: (22).sp),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Bookings',
          style: GoogleFonts.poppins(
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Scrollable Cards List
          Expanded(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: (16).w,
                vertical: (8).h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Upcoming Trip Card with Tracker
                  _buildUpcomingTripTrackerCard(),
                  SizedBox(height: (22).h),

                  // 2. Trip Information 6-Box Grid Card
                  _buildTripInformationCard(),
                  SizedBox(height: (22).h),

                  // 3. Vehicle Details Card
                  _buildVehicleDetailsCard(context),
                  SizedBox(height: (22).h),

                  // 4. Booking Details Card
                  _buildBookingDetailsCard(),
                  SizedBox(height: (22).h),

                  // 5. Driver Tracking Notice Box
                  _buildDriverTrackingNoticeBox(),
                  SizedBox(height: (22).h),
                ],
              ),
            ),
          ),

          // Bottom Action: "Close" Button
          Container(
            padding: EdgeInsets.fromLTRB(
              (16).w,
              (10).h,
              (16).w,
              (12).h + bottomPadding,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: (8).r,
                  offset: Offset(0, -(2).h),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: (46).h,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(
                    color: Color(0xFFFECDD3),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((24).r),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  'Close',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFE11D48),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 1. UPCOMING TRIP & TIMELINE TRACKER CARD
  // ===========================================================================
  Widget _buildUpcomingTripTrackerCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (10).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: (32).w,
                height: (32).w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F7FA),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.explore_outlined,
                    color: cyanBrand,
                    size: (22).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Upcoming Trip',
                style: GoogleFonts.poppins(
                  fontSize: (14.5).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const Spacer(),
              // Green Confirmed badge
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (3.5).h,
                ),
                decoration: BoxDecoration(
                  color: greenBadgeBg,
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: (5).w,
                      height: (5).w,
                      decoration: const BoxDecoration(
                        color: greenBrand,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Text(
                      'Confirmed',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        fontWeight: FontWeight.w600,
                        color:const Color(0xFF00875A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (20).h),

          // Van Thumbnail & Trip Summary
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (110).w,
                height: (90).h,
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 25, 51, 78),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/vehicle_example_image_2.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.directions_bus_rounded,
                      size: (36).sp,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ),
              SizedBox(width: (13).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coimbatore → Ooty',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      'Booking ID: #B794539',
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: (11.5).sp,
                          color: cyanBrand,
                        ),
                        SizedBox(width: (4).w),
                        Expanded(
                          child: Text(
                            'Nov 22, 2026 · 07:00 AM',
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
                        Icon(
                          Icons.directions_bus_outlined,
                          size: (12).sp,
                          color: cyanBrand,
                        ),
                        SizedBox(width: (4).w),
                        Expanded(
                          child: Text(
                            'Tempo Traveller · 17 Seats',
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

          SizedBox(height: (20).h),

          // 4-Stage Timeline Tracker matching Figma Android Large - 32
          _buildStageTimelineTracker(),
        ],
      ),
    );
  }

  /// 4-Stage Timeline Tracker:
  /// (✓) Confirmed  ----  (2) On the Way  ----  (3) Trip Live  ----  (4) Completed
  Widget _buildStageTimelineTracker() {
    return Column(
      children: [
        Row(
          children: [
            // Stage 1: Confirmed (Active / Done)
            Container(
              width: (24).w,
              height: (24).w,
              decoration: const BoxDecoration(
                color: cyanBrand,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: (15).sp,
                ),
              ),
            ),

            // Connecting Line 1-2 (Active Teal)
            Expanded(
              child: Container(
                height: (2.5).h,
                color: cyanBrand,
              ),
            ),

            // Stage 2: On the Way (Pending)
            Container(
              width: (24).w,
              height: (24).w,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  '2',
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
            ),

            // Connecting Line 2-3 (Inactive Gray)
            Expanded(
              child: Container(
                height: (2).h,
                color: const Color(0xFFE2E8F0),
              ),
            ),

            // Stage 3: Trip Live (Pending)
            Container(
              width: (24).w,
              height: (24).w,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  '3',
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
            ),

            // Connecting Line 3-4 (Inactive Gray)
            Expanded(
              child: Container(
                height: (2).h,
                color: const Color(0xFFE2E8F0),
              ),
            ),

            // Stage 4: Completed (Pending)
            Container(
              width: (24).w,
              height: (24).w,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFCBD5E1),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  '4',
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    fontWeight: FontWeight.w600,
                    color: subText,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: (10).h),

        // Labels underneath each milestone
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: (55).w,
              child: Text(
                'Confirmed',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (9.5).sp,
                  fontWeight: FontWeight.w700,
                  color: cyanBrand,
                ),
              ),
            ),
            SizedBox(
              width: (64).w,
              child: Text(
                'On the Way',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (9.5).sp,
                  fontWeight: FontWeight.w500,
                  color: subText,
                ),
              ),
            ),
            SizedBox(
              width: (54).w,
              child: Text(
                'Trip Live',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (9.5).sp,
                  fontWeight: FontWeight.w500,
                  color: subText,
                ),
              ),
            ),
            SizedBox(
              width: (58).w,
              child: Text(
                'Completed',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (9.5).sp,
                  fontWeight: FontWeight.w500,
                  color: subText,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ===========================================================================
  // 2. TRIP INFORMATION CARD (Soft Mint Tint with 6 Grid Boxes)
  // ===========================================================================
  Widget _buildTripInformationCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF9),
        borderRadius: BorderRadius.circular((18).r),
        border: Border.all(
          color: const Color(0xFFCCFBF1),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 10,),
          // Header Row
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: const BoxDecoration(
                  color: Color(0xFFCCFBF1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.explore_outlined,
                    color: const Color(0xFF0F766E),
                    size: (20).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Trip Information',
                style: GoogleFonts.poppins(
                  fontSize: (15).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
            ],
          ),
          SizedBox(height: (22).h),

          // 2 Columns x 3 Rows Grid
          Row(
            children: [
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Travel Date',
                  value: 'Nov 22, 2026',
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.access_time_rounded,
                  label: 'Departure Time',
                  value: '07:00 AM',
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),

          Row(
            children: [
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.location_on_outlined,
                  label: 'Pickup',
                  value: 'Coimbatore',
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.near_me_outlined,
                  label: 'Drop',
                  value: 'Ooty',
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),

          Row(
            children: [
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.directions_bus_outlined,
                  label: 'Vehicle',
                  value: 'Tempo Traveller',
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: _buildInfoGridTile(
                  icon: Icons.event_seat_outlined,
                  label: 'Seats',
                  value: '17 Seats',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Individual White Info Grid Box
  Widget _buildInfoGridTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (10).w,
        vertical: (8).h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: (28).w,
            height: (28).w,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular((8).r),
            ),
            child: Center(
              child: Icon(icon, size: (15).sp, color: cyanBrand),
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: (9).sp,
                    fontWeight: FontWeight.w400,
                    color: subText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. VEHICLE DETAILS CARD
  // ===========================================================================
  Widget _buildVehicleDetailsCard(BuildContext context) {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with "View Vehicle →" link
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F7FA),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.directions_bus_rounded,
                    color: cyanBrand,
                    size: (18).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Vehicle Details',
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Viewing vehicle specifications',
                        style: GoogleFonts.poppins(),
                      ),
                      duration: const Duration(seconds: 1),
                      backgroundColor: cyanBrand,
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Vehicle',
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w600,
                        color: cyanBrand,
                      ),
                    ),
                    SizedBox(width: (2).w),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: (12).sp,
                      color: cyanBrand,
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: (16).h),

          // Vehicle Thumbnail + Specs + Amenity Badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: (80).w,
                height: (68).h,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                padding: EdgeInsets.all((2).w),
                child: Center(
                  child: Image.asset(
                    'Assets/traveller_module/home_assets/tembo_image_1.png',
                    fit: BoxFit.fitHeight,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.airport_shuttle_rounded,
                      size: (32).sp,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ),
              SizedBox(width: (10).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: (5).w,
                      runSpacing: (4).h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Force Tempo Traveller',
                          style: GoogleFonts.poppins(
                            fontSize: (12.7).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (6).w,
                            vertical: (2).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular((6).r),
                          ),
                          child: Text(
                            'AC Deluxe',
                            style: GoogleFonts.poppins(
                              fontSize: (7.5).sp,
                              fontWeight: FontWeight.w700,
                              color: subText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: (8).h),

                    // Amenities Wrap matching UI: AC · Pushback · Wi-Fi · Charging
                    Wrap(
                      spacing: (6).w,
                      runSpacing: (4).h,
                      children: [
                        _buildAmenityPill('AC'),
                        _buildAmenityPill('Pushback'),
                        _buildAmenityPill('Wi-Fi'),
                        _buildAmenityPill('Charging'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Small cyan pill for vehicle amenity
  Widget _buildAmenityPill(String label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (7).w, vertical: (2.5).h),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F7FA),
        borderRadius: BorderRadius.circular((12).r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: (4).w,
            height: (4).w,
            decoration: const BoxDecoration(
              color: cyanBrand,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: (4).w),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (9).sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0E7490),
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. BOOKING DETAILS CARD
  // ===========================================================================
  Widget _buildBookingDetailsCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((18).r),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 10,),
          // Header Row
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F7FA),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.assignment_outlined,
                    color: cyanBrand,
                    size: (20).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Booking Details',
                style: GoogleFonts.poppins(
                  fontSize: (15).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),

          // Total Seats
          _buildDetailRow(
            label: 'Total Seats',
            valueWidget: Text(
              '17 Seats',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w700,
                color: darkText,
              ),
            ),
          ),
          SizedBox(height: (14).h),

          // Trip Status
          _buildDetailRow(
            label: 'Trip Status',
            valueWidget: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (8).w,
                vertical: (2.5).h,
              ),
              decoration: BoxDecoration(
                color: greenBadgeBg,
                borderRadius: BorderRadius.circular((8).r),
              ),
              child: Text(
                'Confirmed',
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  fontWeight: FontWeight.w600,
                  color: greenBrand,
                ),
              ),
            ),
          ),
          SizedBox(height: (14).h),

          // Booked On
          _buildDetailRow(
            label: 'Booked On',
            valueWidget: Text(
              'Nov 18, 2026 · 10:34 AM',
              style: GoogleFonts.poppins(
                fontSize: (11).sp,
                fontWeight: FontWeight.w500,
                color: subText,
              ),
            ),
          ),
          SizedBox(height: (14).h),

          // Payment Status
          _buildDetailRow(
            label: 'Payment Status',
            valueWidget: Container(
              padding: EdgeInsets.symmetric(
                horizontal: (8).w,
                vertical: (2.5).h,
              ),
              decoration: BoxDecoration(
                color: greenBadgeBg,
                borderRadius: BorderRadius.circular((8).r),
              ),
              child: Text(
                '✓ Paid in Full',
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  fontWeight: FontWeight.w600,
                  color: greenBrand,
                ),
              ),
            ),
          ),
          SizedBox(height: (16).h),

          // Amount Paid (Large Bold)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Amount Paid',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w400,
                      color: subText,
                    ),
                  ),
                  Text(
                    'UPI / Online',
                    style: GoogleFonts.poppins(
                      fontSize: (9.5).sp,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(Icons.currency_rupee_outlined,size: (18).sp,),

                  Text(
                    '14,500',
                    style: GoogleFonts.poppins(
                      fontSize: (18).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: (10).h,)
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required Widget valueWidget,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: (12).sp,
            fontWeight: FontWeight.w400,
            color: subText,
          ),
        ),
        valueWidget,
      ],
    );
  }

  // ===========================================================================
  // 5. DRIVER TRACKING NOTICE BOX
  // ===========================================================================
  Widget _buildDriverTrackingNoticeBox() {
    return Container(
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FEE7),
        borderRadius: BorderRadius.circular((14).r),
        border: Border.all(
          color: const Color(0xFFD9F99D),
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.near_me_outlined,
            size: (16).sp,
            color: const Color(0xFF4D7C0F),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF334155),
                  height: 1.45,
                ),
                children: const [
                  TextSpan(
                    text:
                        'Driver allocation & live vehicle tracking coordinates will become active ',
                  ),
                  TextSpan(
                    text: '2 hours prior',
                    style: TextStyle(color: Color(0xFF334155) ,fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: ' to departure on '),
                  TextSpan(
                    text: 'Nov 22, 2026.',
                    style: TextStyle(color: Color(0xFF334155),fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
