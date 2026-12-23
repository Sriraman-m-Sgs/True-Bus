import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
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
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cyanBrandDark = Color(0xFF0097A7);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);
  static const Color cardBorderColor = Color(0xFFF1F5F9);
  static const Color greenVerified = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingProvider>().clearTermsValidation();
    });
  }

  void _onFinalConfirmBooking() {
    final bookingProvider = context.read<BookingProvider>();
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

    // Navigate to Payment Screen matching Figma mockup
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          amount: '₹28,750',
          vehicleTitle: widget.vehicleTitle,
          vehicleImage: widget.vehicleImage,
          vehicleSpecs: widget.vehicleSpecs,
          tripPurpose: widget.tripPurpose ?? bookingProvider.selectedTripPurpose,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final String vehicleName = widget.vehicleTitle ?? 'Tempo Traveller';
    final String vehicleImg = widget.vehicleImage ??
        'Assets/traveller_module/home_assets/traveler_example_image_1.png';
    final String vehicleInfo =
        widget.vehicleSpecs ?? '• 17 Seater • 1 + 1 Executive';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.symmetric(
                  horizontal: (16).w,
                  vertical: (12).h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card 1: Plan your group trip + Vehicle summary + Operator banner
                    _buildPlanTripCard(
                      vehicleTitle: vehicleName,
                      vehicleImage: vehicleImg,
                      vehicleSpecs: vehicleInfo,
                    ),

                    SizedBox(height: (22).h),

                    // Card 2: Fare & Payment Card
                    _buildFareAndPaymentCard(),

                    SizedBox(height: (22).h),

                    // Terms & Conditions Checkbox
                    _buildTermsCheckbox(),

                    SizedBox(height: (26).h),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Bar: Total Payable & Confirm Booking
            _buildBottomActionBar(),
          ],
        ),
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

  /// Card 1: Plan your group trip + Vehicle summary + Operator banner
  Widget _buildPlanTripCard({
    required String vehicleTitle,
    required String vehicleImage,
    required String vehicleSpecs,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: (12).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((16).r),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB((14).w, (14).h, (14).w, (14).h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plan your group trip',
                    style: GoogleFonts.poppins(
                      fontSize: (16).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                  SizedBox(height: (6).h),
                  Text(
                    'Share your trip details to get a customized quote directly from ABC Travels.',
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: FontWeight.w400,
                      color: subTextColor,
                      height: 1.35,
                    ),
                  ),
                  SizedBox(height: (16).h),

                  // Dotted Divider matching mockup
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final boxWidth = constraints.constrainWidth();
                      const dashWidth = 3.0;
                      const dashSpace = 3.0;
                      final dashCount =
                          (boxWidth / (dashWidth + dashSpace)).floor();
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(dashCount, (_) {
                          return SizedBox(
                            width: dashWidth,
                            height: 1.0,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                  SizedBox(height: (16).h),

                  // Vehicle Summary Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular((10).r),
                        child: SizedBox(
                          width: (76).w,
                          height: (56).h,
                          child: Image.asset(
                            vehicleImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stackTrace) => Container(
                              color: const Color(0xFFF1F5F9),
                              child: const Center(
                                child: Icon(
                                  Icons.airport_shuttle_rounded,
                                  color: cyanBrand,
                                  size: 30,
                                ),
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
                              vehicleTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: (13.5).sp,
                                fontWeight: FontWeight.w700,
                                color: darkTextColor,
                              ),
                            ),
                            SizedBox(height: (2).h),
                            Text(
                              vehicleSpecs,
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w400,
                                color: subTextColor,
                              ),
                            ),
                            SizedBox(height: (4).h),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'Assets/traveller_module/images/Verified.png',
                                  width: (13).w,
                                  height: (13).w,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, error, stackTrace) => Icon(
                                    Icons.check_circle_rounded,
                                    size: (13).sp,
                                    color: const Color(0xFF007D56),
                                  ),
                                ),
                                SizedBox(width: (4).w),
                                Text(
                                  'Verified Owner',
                                  style: GoogleFonts.poppins(
                                    fontSize: (10.5).sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF007D56),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Operator details strip spanning edge-to-edge at bottom of card
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: (14).w,
                vertical: (10).h,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFFD7ECEE),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'ABC Travels',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkTextColor,
                        ),
                      ),
                      Text(
                        ' • ',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w600,
                          color: subTextColor,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Chennai, Tamil Nadu',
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
                  SizedBox(height: (4).h),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: (13).sp,
                        color: const Color(0xFF007A87),
                      ),
                      SizedBox(width: (4).w),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Usually confirms bookings within ',
                                style: GoogleFonts.poppins(
                                  fontSize: (10.5).sp,
                                  color: const Color(0xFF007A87),
                                ),
                              ),
                              TextSpan(
                                text: '15 mins',
                                style: GoogleFonts.poppins(
                                  fontSize: (10.5).sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF007A87),
                                ),
                              ),
                            ],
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
      ),
    );
  }

  /// Card 2: Fare & Payment Card
  Widget _buildFareAndPaymentCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: (12).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with wallet_icon_4.png from assets
          Row(
            children: [
              Image.asset(
                'Assets/traveller_module/home_assets/wallet_icon_4.png',
                width: (20).w,
                height: (20).w,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => Icon(
                  Icons.account_balance_wallet_outlined,
                  size: (20).sp,
                  color: cyanBrand,
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Fare & payment',
                style: GoogleFonts.poppins(
                  fontSize: (16).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: (6).h),
          Text(
            'Transparent vehicle pricing with verified owner guarantee.',
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: subTextColor,
            ),
          ),
          SizedBox(height: (16).h),

          // Mint/Teal Trip Fare (Estimated) Box with asset background image
          Container(
            width: double.infinity,
            padding: EdgeInsets.all((14).w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((14).r),
              image: const DecorationImage(
                image: AssetImage(
                  'Assets/traveller_module/images/background_screen _image_1.png',
                ),
                fit: BoxFit.cover,
              ),
              border: Border.all(color: const Color(0xFFB2DFDB), width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF007D56).withValues(alpha: 0.08),
                  blurRadius: (8).r,
                  offset: Offset(0, (2).h),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'TRIP FARE (ESTIMATED)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF007D56),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (3).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488),
                            borderRadius: BorderRadius.circular((10).r),
                          ),
                          child: Text(
                            'Best Rate',
                            style: GoogleFonts.poppins(
                              fontSize: (9.5).sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(height: (2).h),
                        Text(
                          'No hidden charges',
                          style: GoogleFonts.poppins(
                            fontSize: (8.5).sp,
                            color: subTextColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: (10).h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      'Assets/traveller_module/home_assets/rupee_icon_1.png',
                      height: (18).h,
                      width: (12).w,
                      fit: BoxFit.contain,
                      color: const Color(0xFF134E4A),
                      errorBuilder: (_, error, stackTrace) => Text(
                        '₹ ',
                        style: GoogleFonts.poppins(
                          fontSize: (22).sp,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF134E4A),
                        ),
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Text(
                      '28,000',
                      style: GoogleFonts.poppins(
                        fontSize: (22).sp,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF134E4A),
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Text(
                      'INCL. GST',
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w600,
                        color: subTextColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (6).h),
                Text(
                  'Final fare may vary as per service confirmation.',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    color: subTextColor,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: (22).h),

          // Fare breakdown title
          Text(
            'Fare breakdown',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (14).h),

          // Row 1: Estimated trip fare
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Estimated trip fare',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: subTextColor,
                  ),
                ),
              ),
              Text(
                '₹28,000',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),

          // Row 2: GST
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'GST',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: subTextColor,
                  ),
                ),
              ),
              Text(
                'INCLUDED',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w600,
                  color: greenVerified,
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),

          // Row 3: Platform charges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Platform charges',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: subTextColor,
                  ),
                ),
              ),
              Text(
                '₹750',
                style: GoogleFonts.poppins(
                  fontSize: (12.5).sp,
                  fontWeight: FontWeight.w600,
                  color: cyanBrandDark,
                ),
              ),
            ],
          ),
          SizedBox(height: (14).h),

          // Estimated total Pill Container
          Container(
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
            decoration: BoxDecoration(
              color: const Color(0xFFE2F9F5),
              borderRadius: BorderRadius.circular((10).r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: (6).r,
                  offset: Offset(0, (2).h),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Estimated total',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                ),
                Text(
                  '₹28,750',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF16AFC0),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: (24).h),

          // Section: What may change your final fare?
          Text(
            'What may change your final fare?',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (16).h),

          _buildChangeFactorRow(
            assetIcon: 'Assets/traveller_module/images/map_icon_1.png',
            icon: Icons.alt_route_rounded,
            title: 'Route or distance changes',
            subtitle:
                'Additional distance or route modifications may affect the final fare.',
          ),
          SizedBox(height: (18).h),

          _buildChangeFactorRow(
            icon: Icons.access_time_rounded,
            title: 'Trip duration',
            subtitle:
                'Extra travel time or extended usage may incur additional charges.',
          ),
          SizedBox(height: (18).h),

          _buildChangeFactorRow(
            assetIcon: 'Assets/traveller_module/images/wallet_icon_3.png',
            icon: Icons.receipt_long_outlined,
            title: 'Tolls & permits',
            subtitle:
                'Applicable tolls, parking and state/national permits may be charged separately.',
          ),
          SizedBox(height: (18).h),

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

  /// Bottom Sticky Action Bar: Total Payable & Confirm Booking Button
  Widget _buildBottomActionBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (10).h),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Total Payable Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PAYABLE',
                      style: GoogleFonts.poppins(
                        fontSize: (9.5).sp,
                        fontWeight: FontWeight.w700,
                        color: subTextColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: (1).h),
                    Text(
                      '₹28,750',
                      style: GoogleFonts.poppins(
                        fontSize: (18).sp,
                        fontWeight: FontWeight.w800,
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
                  color: const Color(0xFFF0FDFA),
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(color: const Color(0xFFCCFBF1)),
                ),
                child: Text(
                  'Booking Guarantee',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0D9488),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: (8).h),

          // Big Confirm Booking Button
          SizedBox(
            width: double.infinity,
            height: (48).h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cyanBrand,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              onPressed: _onFinalConfirmBooking,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Confirm Booking',
                    style: GoogleFonts.poppins(
                      fontSize: (14.5).sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: (6).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (18).sp,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: (6).h),

          // Secure booking caption with lock_icon_1.png from assets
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
                  'Demo request preview · Payment & server confirmation pending',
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
    );
  }
}
