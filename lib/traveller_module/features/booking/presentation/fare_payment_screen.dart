import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class FarePaymentScreen extends StatefulWidget {
  final String? vehicleTitle;
  final String? vehicleImage;
  final String? vehicleSpecs;
  final String? tripType;
  final String? pickupLocation;
  final String? destinationLocation;
  final DateTime? departureDate;
  final DateTime? returnDate;
  final TimeOfDay? pickupTime;
  final String? passengerCount;
  final String? specialRequirements;
  final String? tripPurpose;
  final String? contactName;
  final String? contactPhone;
  final String? contactEmail;

  const FarePaymentScreen({
    super.key,
    this.vehicleTitle,
    this.vehicleImage,
    this.vehicleSpecs,
    this.tripType,
    this.pickupLocation,
    this.destinationLocation,
    this.departureDate,
    this.returnDate,
    this.pickupTime,
    this.passengerCount,
    this.specialRequirements,
    this.tripPurpose,
    this.contactName,
    this.contactPhone,
    this.contactEmail,
  });

  @override
  State<FarePaymentScreen> createState() => _FarePaymentScreenState();
}

class _FarePaymentScreenState extends State<FarePaymentScreen> {
  static const Color cyanBrand = BookingWebsiteTheme.darkTeal;
  static const Color cyanBrandDark = BookingWebsiteTheme.tealAccent;
  static const Color darkTextColor = BookingWebsiteTheme.darkTeal;
  static const Color subTextColor = BookingWebsiteTheme.mutedText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingProvider>().clearTermsValidation();
    });
  }

  bool _isBackendBusId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return false;
    final lower = trimmed.toLowerCase();
    if (lower == '0' ||
        lower.startsWith('phase') ||
        lower.startsWith('veh_') ||
        lower.startsWith('sample_')) {
      return false;
    }
    return true;
  }

  Future<void> _onFinalConfirmBooking() async {
    final bookingProvider = context.read<BookingProvider>();
    if (bookingProvider.isSubmittingBooking) return;

    if (!bookingProvider.validateTermsOnConfirm()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please accept the Terms & Conditions and Booking Policy to proceed.',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: FormValidationHelper.errorBorderColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    EnquiryProvider? enquiryProvider;
    try {
      enquiryProvider = context.read<EnquiryProvider>();
    } catch (_) {}

    final bool hasSession = await BookingProvider.hasAuthenticatedSession();
    if (!mounted) return;
    final String busId =
        (bookingProvider.vehicleId ?? bookingProvider.vehicle?.vehicleId ?? '')
            .trim();
    if (hasSession && _isBackendBusId(busId)) {
      final outcome = await bookingProvider.submitBooking();
      if (!mounted) return;

      if (!outcome.success || outcome.response == null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(outcome.message, style: GoogleFonts.poppins()),
            backgroundColor: FormValidationHelper.errorBorderColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final created = outcome.response!;
      try {
        await enquiryProvider?.fetchMyBookings(forceRefresh: true);
      } catch (_) {}
      if (!mounted) return;

      final String routeText = (bookingProvider.pickupLocation.isNotEmpty &&
              bookingProvider.destinationLocation.isNotEmpty)
          ? '${bookingProvider.pickupLocation} → ${bookingProvider.destinationLocation}'
          : '';

      navigator.pushReplacement(
        MaterialPageRoute(
          builder: (_) => BookingDetailsScreen(
            bookingId: created.bookingId,
            bookingCode: created.bookingCode,
            title: widget.vehicleTitle ??
                bookingProvider.vehicleTitle ??
                bookingProvider.vehicle?.vehicleName ??
                'Bus Booking',
            imageAsset: bookingProvider.vehicle?.primaryPhoto ??
                widget.vehicleImage ??
                bookingProvider.vehicleImage,
            route: routeText.isNotEmpty ? routeText : null,
            seatsBooked: bookingProvider.passengerCount.isNotEmpty
                ? '${bookingProvider.passengerCount} Passengers'
                : null,
            bookingStatus: created.resolvedStatusLabel.isNotEmpty
                ? created.resolvedStatusLabel
                : 'Pending',
            totalPaid: formatCurrencyAmount(created.totalAmount),
            advanceAmount: formatCurrencyAmount(created.advanceAmount),
            balanceAmount: formatCurrencyAmount(created.balanceAmount),
            paymentStatus: created.paymentStatus.isNotEmpty
                ? formatBookingDisplayPaymentStatus(created.paymentStatus)
                : 'Unpaid',
            tripPurpose:
                widget.tripPurpose ?? bookingProvider.selectedTripPurpose,
            vehicle: bookingProvider.vehicle,
            useRemoteApiDetail: true,
            showDefaultBillingFallback: false,
            returnToMyBookingsOnBack: true,
          ),
        ),
      );
      return;
    }

    // Legacy unauthenticated / preview fallback (without hardcoded rupees)
    navigator.push(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          amount: 'Quote pending owner confirmation',
          vehicleTitle: widget.vehicleTitle,
          vehicleImage: widget.vehicleImage,
          vehicleSpecs: widget.vehicleSpecs,
          tripPurpose: widget.tripPurpose ?? bookingProvider.selectedTripPurpose,
        ),
      ),
    );
  }

  String _formatDateRange(DateTime? depart, DateTime? ret, String tripType) {
    if (depart == null) return '-';
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    if (tripType == 'Round trip' && ret != null && ret != depart) {
      return '${fmt(depart)} → ${fmt(ret)}';
    }
    return fmt(depart);
  }

  String _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return '-';
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final bookingProvider = context.watch<BookingProvider>();
    final String busId =
        (bookingProvider.vehicleId ?? bookingProvider.vehicle?.vehicleId ?? '')
            .trim();
    final bool isBackendVehicleFlow = _isBackendBusId(busId);

    final String vehicleName = widget.vehicleTitle ??
        bookingProvider.vehicleTitle ??
        bookingProvider.vehicle?.vehicleName ??
        'Tempo Traveller';
    final String regNo = (bookingProvider.vehicle?.regNumber ?? '').trim();
    final String busDisplay =
        regNo.isNotEmpty ? '$vehicleName ($regNo)' : vehicleName;

    return Scaffold(
      backgroundColor: BookingWebsiteTheme.scaffoldBg(context),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(),

            // 3-Step Website Progress Indicator (Steps 1 & 2 done, Step 3 active)
            const BookingThreeStepHeader(activeStep: 3),

            // Scrollable Content
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: ScreenUtil.maxContentWidth,
                  ),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: (16).w,
                      vertical: (10).h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card 1: Trip Summary (matches Website Step 3)
                        _buildTripSummaryCard(
                          bookingProvider: bookingProvider,
                          busDisplay: busDisplay,
                        ),

                        SizedBox(height: (14).h),

                        // Card 2: Contact Summary (matches Website Step 3)
                        _buildContactSummaryCard(bookingProvider),

                        SizedBox(height: (14).h),

                        // Card 3: Estimated Fare / Fare & Payment Card
                        _buildFareAndPaymentCard(
                          bookingProvider: bookingProvider,
                          isBackendVehicleFlow: isBackendVehicleFlow,
                        ),

                        SizedBox(height: (14).h),

                        // Card 4: Confirmation & Terms Checkbox Card
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all((16).w),
                          decoration: BookingWebsiteTheme.cardDecoration(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTermsCheckbox(),
                              SizedBox(height: (10).h),
                              Text(
                                'I understand this sends a booking request to the vehicle owner; 20% advance is payable only after owner approval.',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: subTextColor,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: (18).h),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Sticky Bar: Total / Policy & Confirm Booking
            _buildBottomActionBar(isBackendVehicleFlow: isBackendVehicleFlow),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryGrid({
    required Widget left,
    required Widget right,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 300) {
          return Column(
            children: [
              left,
              SizedBox(height: (8).h),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            SizedBox(width: (10).w),
            Expanded(child: right),
          ],
        );
      },
    );
  }

  Widget _buildTripSummaryCard({
    required BookingProvider bookingProvider,
    required String busDisplay,
  }) {
    final String tripType = widget.tripType ?? bookingProvider.tripType;
    final String pickup =
        (widget.pickupLocation ?? bookingProvider.pickupLocation).trim();
    final String dest =
        (widget.destinationLocation ?? bookingProvider.destinationLocation)
            .trim();
    final String routeText =
        (pickup.isNotEmpty && dest.isNotEmpty) ? '$pickup → $dest' : '-';
    final String datesText = _formatDateRange(
      widget.departureDate ?? bookingProvider.departureDate,
      widget.returnDate ?? bookingProvider.returnDate,
      tripType,
    );
    final TimeOfDay? pickupTime =
        widget.pickupTime ?? bookingProvider.pickupTime;
    final String timeText =
        (tripType == 'Local trip' && bookingProvider.endTime != null)
            ? '${_formatTimeOfDay(pickupTime)} – ${_formatTimeOfDay(bookingProvider.endTime)}'
            : _formatTimeOfDay(pickupTime);
    final String pax =
        (widget.passengerCount ?? bookingProvider.passengerCount).trim();
    final String km = bookingProvider.approxKm.trim();
    final String paxDistText = [
      if (pax.isNotEmpty) '$pax pax',
      if (km.isNotEmpty) '$km km',
    ].join(' · ');
    final String purpose =
        (widget.tripPurpose ?? bookingProvider.selectedTripPurpose ?? '').trim();
    final String notes =
        (widget.specialRequirements ?? bookingProvider.specialRequirements)
            .trim();

    return Container(
      key: const ValueKey('review_trip_summary_card'),
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trip Summary',
            style: GoogleFonts.poppins(
              fontSize: (16).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (12).h),
          _buildSummaryGrid(
            left: BookingReviewSummaryTile(label: 'Bus', value: busDisplay),
            right: BookingReviewSummaryTile(
              label: 'Trip Type',
              value: tripType,
            ),
          ),
          SizedBox(height: (8).h),
          _buildSummaryGrid(
            left: BookingReviewSummaryTile(label: 'Route', value: routeText),
            right: BookingReviewSummaryTile(label: 'Dates', value: datesText),
          ),
          SizedBox(height: (8).h),
          _buildSummaryGrid(
            left: BookingReviewSummaryTile(
              label: 'Pickup Time',
              value: timeText,
            ),
            right: BookingReviewSummaryTile(
              label: 'Passengers / Distance',
              value: paxDistText.isNotEmpty ? paxDistText : '-',
            ),
          ),
          if (purpose.isNotEmpty || notes.isNotEmpty) ...[
            SizedBox(height: (8).h),
            if (purpose.isNotEmpty && notes.isNotEmpty)
              _buildSummaryGrid(
                left: BookingReviewSummaryTile(
                  label: 'Trip Purpose',
                  value: purpose,
                ),
                right: BookingReviewSummaryTile(
                  label: 'Special Notes',
                  value: notes,
                ),
              )
            else if (purpose.isNotEmpty)
              BookingReviewSummaryTile(label: 'Trip Purpose', value: purpose)
            else
              BookingReviewSummaryTile(label: 'Special Notes', value: notes),
          ],
        ],
      ),
    );
  }

  Widget _buildContactSummaryCard(BookingProvider bookingProvider) {
    final String name =
        (widget.contactName ?? bookingProvider.contactName).trim();
    final String phone =
        (widget.contactPhone ?? bookingProvider.contactPhone).trim();
    final String email =
        (widget.contactEmail ?? bookingProvider.contactEmail).trim();
    final String addressParts = [
      bookingProvider.address.trim(),
      bookingProvider.city.trim(),
      bookingProvider.pincode.trim(),
    ].where((s) => s.isNotEmpty).join(', ');
    final String altParts = [
      bookingProvider.altName.trim(),
      bookingProvider.altMobile.trim(),
      if ((bookingProvider.altRelation ?? '').trim().isNotEmpty)
        '(${bookingProvider.altRelation!.trim()})',
    ].where((s) => s.isNotEmpty).join(' ');
    final String companyParts = [
      bookingProvider.company.trim(),
      bookingProvider.gstin.trim(),
    ].where((s) => s.isNotEmpty).join(' · ');

    return Container(
      key: const ValueKey('review_contact_summary_card'),
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contact Summary',
            style: GoogleFonts.poppins(
              fontSize: (16).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (12).h),
          _buildSummaryGrid(
            left: BookingReviewSummaryTile(
              label: 'Coordinator',
              value: name,
            ),
            right: BookingReviewSummaryTile(
              label: 'Mobile',
              value: phone.isNotEmpty ? '+91 $phone' : '-',
            ),
          ),
          if (email.isNotEmpty || addressParts.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildSummaryGrid(
              left: BookingReviewSummaryTile(
                label: 'Email',
                value: email.isNotEmpty ? email : '-',
              ),
              right: BookingReviewSummaryTile(
                label: 'Boarding Address',
                value: addressParts.isNotEmpty ? addressParts : '-',
              ),
            ),
          ],
          if ((bookingProvider.bookingFor ?? '').trim().isNotEmpty ||
              altParts.isNotEmpty) ...[
            SizedBox(height: (8).h),
            _buildSummaryGrid(
              left: BookingReviewSummaryTile(
                label: 'Booking For',
                value: (bookingProvider.bookingFor ?? '').trim().isNotEmpty
                    ? bookingProvider.bookingFor!.trim()
                    : '-',
              ),
              right: BookingReviewSummaryTile(
                label: 'Alternate Contact',
                value: altParts.isNotEmpty ? altParts : '-',
              ),
            ),
          ],
          if (companyParts.isNotEmpty) ...[
            SizedBox(height: (8).h),
            BookingReviewSummaryTile(
              label: 'Company / GSTIN',
              value: companyParts,
            ),
          ],
        ],
      ),
    );
  }

  /// Top App Bar
  Widget _buildTopAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (8).h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).maybePop(),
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
          SizedBox(width: (12).w),
          Text(
            'Booking',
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

  /// Card 3: Estimated Fare & Breakdown matching Website Step 3
  Widget _buildFareAndPaymentCard({
    required BookingProvider bookingProvider,
    required bool isBackendVehicleFlow,
  }) {
    final String rawRate = (bookingProvider.vehicle?.priceText ?? '').trim();
    final String rateDisplay = rawRate.isEmpty
        ? ''
        : (rawRate.contains('₹') ? rawRate : '₹$rawRate/km');
    final String approxKm = bookingProvider.approxKm.trim();
    final created = bookingProvider.lastCreatedBooking;
    final String backendTotal =
        created != null ? formatCurrencyAmount(created.totalAmount) : '';
    final String backendAdvance =
        created != null ? formatCurrencyAmount(created.advanceAmount) : '';
    final String backendBalance =
        created != null ? formatCurrencyAmount(created.balanceAmount) : '';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'Assets/traveller_module/home_assets/wallet_icon_4.png',
                width: (20).w,
                height: (20).w,
                fit: BoxFit.contain,
                color: BookingWebsiteTheme.darkTeal,
                errorBuilder: (_, error, stackTrace) => Icon(
                  Icons.account_balance_wallet_outlined,
                  size: (20).sp,
                  color: BookingWebsiteTheme.darkTeal,
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Fare & payment',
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

          // Website Dark Teal Gradient Estimated Fare Box
          Container(
            width: double.infinity,
            padding: EdgeInsets.all((16).w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((14).r),
              gradient: const LinearGradient(
                colors: [
                  BookingWebsiteTheme.darkTeal,
                  BookingWebsiteTheme.tealAccent,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isBackendVehicleFlow
                            ? 'Estimated Fare'
                            : 'TRIP FARE (ESTIMATED)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (13).sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (3).h,
                      ),
                      decoration: BoxDecoration(
                        color: BookingWebsiteTheme.limeCta,
                        borderRadius: BorderRadius.circular((10).r),
                      ),
                      child: Text(
                        'Best Rate',
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w700,
                          color: BookingWebsiteTheme.darkTeal,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (12).h),
                if (isBackendVehicleFlow) ...[
                  if (approxKm.isNotEmpty || rateDisplay.isNotEmpty)
                    _buildTealFareRow(
                      label: [
                        if (approxKm.isNotEmpty) '$approxKm km',
                        if (rateDisplay.isNotEmpty) rateDisplay,
                      ].join(' × '),
                      value: backendTotal.isNotEmpty
                          ? backendTotal
                          : 'Computed by server',
                    ),
                  if (backendBalance.isNotEmpty) ...[
                    SizedBox(height: (6).h),
                    _buildTealFareRow(
                      label: 'Balance later (80%)',
                      value: backendBalance,
                    ),
                  ],
                  Divider(
                    color: Colors.white.withValues(alpha: 0.2),
                    height: (18).h,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '20% Advance',
                          style: GoogleFonts.poppins(
                            fontSize: (14).sp,
                            fontWeight: FontWeight.w700,
                            color: BookingWebsiteTheme.limeCta,
                          ),
                        ),
                      ),
                      Text(
                        backendAdvance.isNotEmpty
                            ? backendAdvance
                            : 'After approval',
                        style: GoogleFonts.poppins(
                          fontSize: (14).sp,
                          fontWeight: FontWeight.w800,
                          color: BookingWebsiteTheme.limeCta,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (8).h),
                  Text(
                    '₹0 charged now. You pay the 20% advance only after the bus owner accepts your trip.',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: Colors.white.withValues(alpha: 0.85),
                      height: 1.35,
                    ),
                  ),
                ] else ...[
                  Text(
                    'Quote pending confirmation',
                    style: GoogleFonts.poppins(
                      fontSize: (17).sp,
                      fontWeight: FontWeight.w800,
                      color: BookingWebsiteTheme.limeCta,
                    ),
                  ),
                  SizedBox(height: (4).h),
                  Text(
                    'Fare details will be confirmed once the owner responds to your request.',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (!isBackendVehicleFlow) ...[
            SizedBox(height: (16).h),
            Container(
              padding:
                  EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.completedPillBg,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(
                  color: BookingWebsiteTheme.completedPillBorder,
                ),
              ),
              child: Text(
                'Fare breakdown is calculated dynamically when booking a listed vehicle.',
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  fontWeight: FontWeight.w500,
                  color: BookingWebsiteTheme.completedText,
                ),
              ),
            ),
          ],

          SizedBox(height: (18).h),

          // Section: What may change your final fare?
          Text(
            'What may change your final fare?',
            style: GoogleFonts.poppins(
              fontSize: (13).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (12).h),

          _buildChangeFactorRow(
            assetIcon: 'Assets/traveller_module/images/map_icon_1.png',
            icon: Icons.alt_route_rounded,
            title: 'Route or distance changes',
            subtitle:
                'Additional distance or route modifications may affect the final fare.',
          ),
          SizedBox(height: (12).h),

          _buildChangeFactorRow(
            assetIcon: 'Assets/traveller_module/images/wallet_icon_3.png',
            icon: Icons.receipt_long_outlined,
            title: 'Tolls & permits',
            subtitle:
                'Applicable tolls, parking and state/national permits may be charged separately.',
          ),
          SizedBox(height: (12).h),

          _buildChangeFactorRow(
            assetIcon: 'Assets/traveller_module/images/ticket_icon_2.png',
            icon: Icons.check_circle_outline_rounded,
            title: 'Final fare confirmation',
            subtitle:
                'The vehicle owner will confirm any applicable changes before the trip.',
          ),
        ],
      ),
    );
  }

  Widget _buildTealFareRow({required String label, required String value}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ),
        SizedBox(width: (8).w),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: (12).sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  /// Change factor tile with round icon badge
  Widget _buildChangeFactorRow({
    IconData? icon,
    String? assetIcon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: (32).w,
          height: (32).w,
          decoration: const BoxDecoration(
            color: Color(0xFFD7ECEE),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: assetIcon != null
                ? Image.asset(
                    assetIcon,
                    width: (16).w,
                    height: (16).w,
                    fit: BoxFit.contain,
                    color: const Color(0xFF16AFC0),
                    errorBuilder: (_, error, stackTrace) => Icon(
                      icon ?? Icons.info_outline_rounded,
                      size: (16).sp,
                      color: const Color(0xFF16AFC0),
                    ),
                  )
                : Icon(
                    icon,
                    size: (16).sp,
                    color: const Color(0xFF16AFC0),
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
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
              SizedBox(height: (2).h),
              Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: (10.5).sp,
                  color: subTextColor,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Checkbox: I agree to Terms & Conditions and Booking Policy
  Widget _buildTermsCheckbox() {
    final bookingProvider = context.watch<BookingProvider>();
    final agreeToTerms = bookingProvider.agreeToTerms;
    final hasTermsError = bookingProvider.termsValidationError;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: (22).w,
          height: (22).w,
          child: Checkbox(
            key: const ValueKey('fare_terms_checkbox'),
            value: agreeToTerms,
            activeColor: cyanBrand,
            checkColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((4).r),
            ),
            side: BorderSide(
              color: hasTermsError
                  ? FormValidationHelper.errorBorderColor
                  : const Color(0xFF00BDD6),
              width: 1.5,
            ),
            onChanged: (val) {
              context.read<BookingProvider>().setAgreeToTerms(val ?? false);
            },
          ),
        ),
        SizedBox(width: (8).w),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'I agree to the ',
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: darkTextColor,
              ),
              children: [
                TextSpan(
                  text: 'Terms & Conditions',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w600,
                    color: cyanBrandDark,
                  ),
                ),
                TextSpan(
                  text: ' and ',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    color: darkTextColor,
                  ),
                ),
                TextSpan(
                  text: 'Booking Policy',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w600,
                    color: cyanBrandDark,
                  ),
                ),
                TextSpan(
                  text: ' of True Travel.',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    color: darkTextColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Bottom Sticky Action Bar: Total / Back & Confirm Booking Button
  Widget _buildBottomActionBar({required bool isBackendVehicleFlow}) {
    final bool isSubmitting =
        context.watch<BookingProvider>().isSubmittingBooking;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: BookingWebsiteTheme.cardBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: BookingWebsiteTheme.darkTeal.withValues(alpha: 0.06),
            blurRadius: (10).r,
            offset: Offset(0, -(2).h),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isBackendVehicleFlow) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ESTIMATED QUOTE',
                            style: GoogleFonts.poppins(
                              fontSize: (9.5).sp,
                              fontWeight: FontWeight.w700,
                              color: subTextColor,
                              letterSpacing: 0.5,
                            ),
                          ),
                          SizedBox(height: (1).h),
                          Text(
                            'Confirm to request quote',
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (10).w,
                        vertical: (4).h,
                      ),
                      decoration: BoxDecoration(
                        color: BookingWebsiteTheme.completedPillBg,
                        borderRadius: BorderRadius.circular((12).r),
                        border: Border.all(
                          color: BookingWebsiteTheme.completedPillBorder,
                        ),
                      ),
                      child: Text(
                        'Booking Guarantee',
                        style: GoogleFonts.poppins(
                          fontSize: (10.5).sp,
                          fontWeight: FontWeight.w700,
                          color: BookingWebsiteTheme.completedText,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (8).h),
              ],

              // Action Row: [← Back] + Lime-Green [Confirm Booking]
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: (48).h,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEEF5F4),
                          foregroundColor: darkTextColor,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(horizontal: (6).w),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular((14).r),
                          ),
                        ),
                        onPressed: isSubmitting
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_back,
                                size: (17).sp,
                                color: darkTextColor,
                              ),
                              SizedBox(width: (4).w),
                              Text(
                                'Back',
                                style: GoogleFonts.poppins(
                                  fontSize: (13.5).sp,
                                  fontWeight: FontWeight.w600,
                                  color: darkTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: (10).w),
                  Expanded(
                    flex: 7,
                    child: SizedBox(
                      height: (48).h,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: BookingWebsiteTheme.limeCta,
                          foregroundColor: BookingWebsiteTheme.darkTeal,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular((14).r),
                          ),
                        ),
                        onPressed:
                            isSubmitting ? null : _onFinalConfirmBooking,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isSubmitting) ...[
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: BookingWebsiteTheme.darkTeal,
                                  ),
                                ),
                                SizedBox(width: (8).w),
                              ],
                              Text(
                                isSubmitting
                                    ? 'Submitting...'
                                    : 'Confirm Booking',
                                style: GoogleFonts.poppins(
                                  fontSize: (14).sp,
                                  fontWeight: FontWeight.w700,
                                  color: BookingWebsiteTheme.darkTeal,
                                ),
                              ),
                              if (!isSubmitting) ...[
                                SizedBox(width: (6).w),
                                Icon(
                                  Icons.send_rounded,
                                  size: (16).sp,
                                  color: BookingWebsiteTheme.darkTeal,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: (6).h),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'Assets/traveller_module/home_assets/lock_icon_1.png',
                    width: (13).w,
                    height: (13).w,
                    fit: BoxFit.contain,
                    errorBuilder: (_, error, stackTrace) => Icon(
                      Icons.lock_outline_rounded,
                      size: (13).sp,
                      color: subTextColor,
                    ),
                  ),
                  SizedBox(width: (5).w),
                  Flexible(
                    child: Text(
                      isBackendVehicleFlow
                          ? '₹0 charged now · Owner approval & server quote'
                          : 'Demo request preview · Payment & server confirmation pending',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: subTextColor,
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
}
