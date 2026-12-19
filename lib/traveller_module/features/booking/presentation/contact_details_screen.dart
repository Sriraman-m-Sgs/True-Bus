import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/fare_payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class ContactDetailsScreen extends StatefulWidget {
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

  const ContactDetailsScreen({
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
  });

  @override
  State<ContactDetailsScreen> createState() => _ContactDetailsScreenState();
}

class _ContactDetailsScreenState extends State<ContactDetailsScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);
  static const Color cardBorderColor = Color(0xFFF1F5F9);
  static const Color greenVerified = Color(0xFF10B981);

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<BookingProvider>().clearContactError();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _onConfirmBooking() {
    final bookingProvider = context.read<BookingProvider>();
    final isValid = bookingProvider.validateAndSaveContact(
      name: _nameController.text,
      phone: _phoneController.text,
      email: _emailController.text,
    );
    if (!isValid) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FarePaymentScreen(
          vehicleTitle: widget.vehicleTitle,
          vehicleImage: widget.vehicleImage,
          vehicleSpecs: widget.vehicleSpecs,
          tripType: widget.tripType,
          pickupLocation: widget.pickupLocation,
          destinationLocation: widget.destinationLocation,
          departureDate: widget.departureDate,
          returnDate: widget.returnDate,
          pickupTime: widget.pickupTime,
          passengerCount: widget.passengerCount,
          specialRequirements: widget.specialRequirements,
          tripPurpose: widget.tripPurpose,
          contactName: bookingProvider.contactName,
          contactPhone: bookingProvider.contactPhone,
          contactEmail: bookingProvider.contactEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final errorMessage = context.watch<BookingProvider>().contactErrorMessage;

    final String vehicleName = widget.vehicleTitle ?? 'Luxury Tourist Bus';
    final String vehicleImg =
        widget.vehicleImage ?? 'Assets/traveller_module/home_assets/bus_example_image_1.png';
    final String vehicleInfo =
        widget.vehicleSpecs ?? '49 Seater · 2 + 2 Pushback';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(),

            // Progress Bar (Step 2 of Booking ~70% fill)
            _buildProgressBar(),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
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

                    SizedBox(height: (16).h),

                    // Card 2: Contact Details Card
                    _buildContactDetailsCard(),

                    if (errorMessage != null) ...[
                      SizedBox(height: (10).h),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: (4).w),
                        child: Text(
                          errorMessage,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],

                    SizedBox(height: (20).h),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Bar: [Back] [Confirm Booking]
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
          SizedBox(width: (8).w),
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

  /// Step 2 Progress Bar (~70% fill matching mockup)
  Widget _buildProgressBar() {
    return Container(
      width: double.infinity,
      height: (7).h,
      margin: EdgeInsets.symmetric(horizontal: (16).w),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular((4).r),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: 0.70,
        child: Container(
          decoration: BoxDecoration(
            color: cyanBrand,
            borderRadius: BorderRadius.circular((4).r),
          ),
        ),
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
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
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
          SizedBox(height: (4).h),
          Text(
            'Share your trip details to get a customized quote directly from ABC Travels.',
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w400,
              color: subTextColor,
              height: 1.35,
            ),
          ),
          SizedBox(height: (12).h),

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
                          Icons.directions_bus_rounded,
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
                        Icon(
                          Icons.check_circle_rounded,
                          size: (13).sp,
                          color: greenVerified,
                        ),
                        SizedBox(width: (4).w),
                        Text(
                          'Verified Owner',
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            fontWeight: FontWeight.w600,
                            color: greenVerified,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (12).h),

          // Operator details strip
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F9F7),
              borderRadius: BorderRadius.circular((10).r),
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
                    SizedBox(width: (6).w),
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
                      size: (12).sp,
                      color: const Color(0xFF0097A7),
                    ),
                    SizedBox(width: (4).w),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Usually confirms booking within ',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                color: const Color(0xFF0097A7),
                              ),
                            ),
                            TextSpan(
                              text: '15 mins',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0097A7),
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
    );
  }

  /// Card 2: Contact Details Form Card
  Widget _buildContactDetailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with person_icon_4.png from assets
          Row(
            children: [
              Image.asset(
                'Assets/traveller_module/home_assets/person_icon_4.png',
                width: (20).w,
                height: (20).w,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => Icon(
                  Icons.person_outline_rounded,
                  size: (20).sp,
                  color: cyanBrand,
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Contact details',
                style: GoogleFonts.poppins(
                  fontSize: (16).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: (4).h),
          Text(
            'ABC Travels will contact you about this trip.',
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: subTextColor,
            ),
          ),
          SizedBox(height: (16).h),

          // Field 1: Full name *
          Text.rich(
            TextSpan(
              text: 'Full name ',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                fontWeight: FontWeight.w600,
                color: darkTextColor,
              ),
              children: [
                TextSpan(
                  text: '*',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: (6).h),
          Builder(
            builder: (context) {
              final invalidFields =
                  context.watch<BookingProvider>().contactInvalidFields;
              final hasNameError = invalidFields.contains('contact_name');
              final radius = BorderRadius.circular((12).r);
              return TextField(
                key: const ValueKey('contact_name_input'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  color: darkTextColor,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your name',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: const Color(0xFF94A3B8),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: (14).w,
                    vertical: (12).h,
                  ),
                  border: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasNameError,
                  ),
                  enabledBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasNameError,
                  ),
                  focusedBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasNameError,
                    normalColor: cyanBrand,
                    normalWidth: 1.5,
                    errorWidth: 1.5,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              );
            },
          ),

          SizedBox(height: (14).h),

          // Field 2: Mobile number *
          Text.rich(
            TextSpan(
              text: 'Mobile number ',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                fontWeight: FontWeight.w600,
                color: darkTextColor,
              ),
              children: [
                TextSpan(
                  text: '*',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFEF4444),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: (6).h),
          Builder(
            builder: (context) {
              final invalidFields =
                  context.watch<BookingProvider>().contactInvalidFields;
              final hasPhoneError = invalidFields.contains('contact_phone');
              final radius = BorderRadius.circular((12).r);
              return TextField(
                key: const ValueKey('contact_phone_input'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  color: darkTextColor,
                ),
                decoration: InputDecoration(
                  hintText: '10-digit mobile number',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: const Color(0xFF94A3B8),
                  ),
                  prefixIcon: Container(
                    padding: EdgeInsets.only(left: (12).w, right: (8).w),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '+91',
                          style: GoogleFonts.poppins(
                            fontSize: (13).sp,
                            fontWeight: FontWeight.w600,
                            color: darkTextColor,
                          ),
                        ),
                        SizedBox(width: (2).w),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: (18).sp,
                          color: const Color(0xFF64748B),
                        ),
                        SizedBox(width: (8).w),
                        Container(
                          width: 1,
                          height: (20).h,
                          color: const Color(0xFFE2E8F0),
                        ),
                      ],
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: (14).w,
                    vertical: (12).h,
                  ),
                  border: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasPhoneError,
                  ),
                  enabledBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasPhoneError,
                  ),
                  focusedBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasPhoneError,
                    normalColor: cyanBrand,
                    normalWidth: 1.5,
                    errorWidth: 1.5,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              );
            },
          ),
          SizedBox(height: (6).h),
          Text(
            'The operator will use this number to reach you.',
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              color: subTextColor,
            ),
          ),

          SizedBox(height: (14).h),

          // Field 3: Email address (optional)
          Text(
            'Email address (optional)',
            style: GoogleFonts.poppins(
              fontSize: (12.5).sp,
              fontWeight: FontWeight.w600,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (6).h),
          Builder(
            builder: (context) {
              final invalidFields =
                  context.watch<BookingProvider>().contactInvalidFields;
              final hasEmailError = invalidFields.contains('contact_email');
              final radius = BorderRadius.circular((12).r);
              return TextField(
                key: const ValueKey('contact_email_input'),
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  color: darkTextColor,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter your email address',
                  hintStyle: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    color: const Color(0xFF94A3B8),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: (14).w,
                    vertical: (12).h,
                  ),
                  border: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasEmailError,
                  ),
                  enabledBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasEmailError,
                  ),
                  focusedBorder: FormValidationHelper.inputBorder(
                    borderRadius: radius,
                    hasError: hasEmailError,
                    normalColor: cyanBrand,
                    normalWidth: 1.5,
                    errorWidth: 1.5,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Bottom Sticky Action Bar: [← Back] [Confirm Booking]
  Widget _buildBottomActionBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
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
      child: Row(
        children: [
          // Back Button
          Expanded(
            flex: 4,
            child: SizedBox(
              height: (48).h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F9),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: (4).w),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: () => Navigator.of(context).maybePop(),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_back,
                      size: (18).sp,
                      color: darkTextColor,
                    ),
                    SizedBox(width: (6).w),
                    Text(
                      'Back',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w600,
                        color: darkTextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),
          // Confirm Booking Button
          Expanded(
            flex: 6,
            child: SizedBox(
              height: (48).h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyanBrand,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((12).r),
                  ),
                ),
                onPressed: _onConfirmBooking,
                child: Text(
                  'Confirm Booking',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
