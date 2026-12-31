import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/fare_payment_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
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
  static const Color cyanBrand = BookingWebsiteTheme.darkTeal;
  static const Color darkTextColor = BookingWebsiteTheme.darkTeal;
  static const Color subTextColor = BookingWebsiteTheme.mutedText;

  static const List<String> _defaultBookingForOptions = [
    'Myself',
    'Family',
    'Company / Group',
    'Someone Else',
  ];

  static const List<String> _defaultRelationOptions = [
    'Friend',
    'Family Member',
    'Colleague',
    'Coordinator',
  ];

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _pincodeController = TextEditingController();
  final TextEditingController _altNameController = TextEditingController();
  final TextEditingController _altMobileController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();
  final TextEditingController _gstinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final bookingProvider = context.read<BookingProvider>();
    if (bookingProvider.contactName.isNotEmpty) {
      _nameController.text = bookingProvider.contactName;
    }
    if (bookingProvider.contactPhone.isNotEmpty) {
      _phoneController.text = bookingProvider.contactPhone;
    }
    if (bookingProvider.contactEmail.isNotEmpty) {
      _emailController.text = bookingProvider.contactEmail;
    }
    if (bookingProvider.address.isNotEmpty) {
      _addressController.text = bookingProvider.address;
    }
    if (bookingProvider.city.isNotEmpty) {
      _cityController.text = bookingProvider.city;
    }
    if (bookingProvider.pincode.isNotEmpty) {
      _pincodeController.text = bookingProvider.pincode;
    }
    if (bookingProvider.altName.isNotEmpty) {
      _altNameController.text = bookingProvider.altName;
    }
    if (bookingProvider.altMobile.isNotEmpty) {
      _altMobileController.text = bookingProvider.altMobile;
    }
    if (bookingProvider.company.isNotEmpty) {
      _companyController.text = bookingProvider.company;
    }
    if (bookingProvider.gstin.isNotEmpty) {
      _gstinController.text = bookingProvider.gstin;
    }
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
    _addressController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    _altNameController.dispose();
    _altMobileController.dispose();
    _companyController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  void _syncOptionalMetadata() {
    context.read<BookingProvider>().setOptionalContactMetadata(
          address: _addressController.text,
          city: _cityController.text,
          pincode: _pincodeController.text,
          altName: _altNameController.text,
          altMobile: _altMobileController.text,
          company: _companyController.text,
          gstin: _gstinController.text.toUpperCase(),
        );
  }

  List<String> get _resolvedBookingForOptions {
    final remote = OwnerListingDropdownConfig.bookingForEntries;
    if (remote.isNotEmpty) {
      return remote.map((e) => e.label).toList(growable: false);
    }
    return _defaultBookingForOptions;
  }

  List<String> get _resolvedRelationOptions {
    final remote = OwnerListingDropdownConfig.altRelationEntries;
    if (remote.isNotEmpty) {
      return remote.map((e) => e.label).toList(growable: false);
    }
    return _defaultRelationOptions;
  }

  void _showOptionPicker({
    required String title,
    required List<String> options,
    required String? currentValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((20).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: (16).h, horizontal: (20).w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: (15.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (10).h),
                ...options.map((option) {
                  final isSelected = currentValue == option;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option,
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? cyanBrand : darkTextColor,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: BookingWebsiteTheme.darkTeal,
                          )
                        : null,
                    onTap: () {
                      onSelected(option);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onConfirmBooking() {
    final bookingProvider = context.read<BookingProvider>();
    _syncOptionalMetadata();
    final isValid = bookingProvider.validateAndSaveContact(
      name: _nameController.text,
      phone: _phoneController.text,
      email: _emailController.text,
    );
    if (!isValid) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FarePaymentScreen(
          vehicleTitle: widget.vehicleTitle ?? bookingProvider.vehicleTitle,
          vehicleImage: widget.vehicleImage ?? bookingProvider.vehicleImage,
          vehicleSpecs: widget.vehicleSpecs ?? bookingProvider.vehicleSpecs,
          tripType: widget.tripType ?? bookingProvider.tripType,
          pickupLocation:
              widget.pickupLocation ?? bookingProvider.pickupLocation,
          destinationLocation:
              widget.destinationLocation ?? bookingProvider.destinationLocation,
          departureDate:
              widget.departureDate ?? bookingProvider.departureDate,
          returnDate: widget.returnDate ?? bookingProvider.returnDate,
          pickupTime: widget.pickupTime ?? bookingProvider.pickupTime,
          passengerCount:
              widget.passengerCount ?? bookingProvider.passengerCount,
          specialRequirements: widget.specialRequirements ??
              bookingProvider.specialRequirements,
          tripPurpose: widget.tripPurpose ?? bookingProvider.selectedTripPurpose,
          contactName: bookingProvider.contactName,
          contactPhone: bookingProvider.contactPhone,
          contactEmail: bookingProvider.contactEmail,
        ),
      ),
    );
  }

  String _formatDateRange(DateTime? depart, DateTime? ret) {
    if (depart == null) return '';
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    if (ret != null && ret != depart) {
      return '${fmt(depart)} → ${fmt(ret)}';
    }
    return fmt(depart);
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final bookingProvider = context.watch<BookingProvider>();
    final errorMessage = bookingProvider.contactErrorMessage;

    final String vehicleName = widget.vehicleTitle ??
        bookingProvider.vehicleTitle ??
        'Luxury Tourist Bus';
    final String vehicleImg = widget.vehicleImage ??
        bookingProvider.vehicleImage ??
        'Assets/traveller_module/home_assets/bus_example_image_1.png';
    final String vehicleInfo = widget.vehicleSpecs ??
        bookingProvider.vehicleSpecs ??
        '49 Seater · 2 + 2 Pushback';
    final String pickup = (widget.pickupLocation ?? bookingProvider.pickupLocation).trim();
    final String dest =
        (widget.destinationLocation ?? bookingProvider.destinationLocation).trim();
    final String routeSummary =
        (pickup.isNotEmpty && dest.isNotEmpty) ? '$pickup → $dest' : '';
    final String dateSummary = _formatDateRange(
      widget.departureDate ?? bookingProvider.departureDate,
      widget.returnDate ?? bookingProvider.returnDate,
    );
    final String pax =
        (widget.passengerCount ?? bookingProvider.passengerCount).trim();
    final String paxSummary = pax.isNotEmpty ? '$pax passengers' : '';

    return Scaffold(
      backgroundColor: BookingWebsiteTheme.scaffoldBg(context),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            _buildTopAppBar(),

            // 3-Step Website Progress Indicator (Step 1 done, Step 2 active)
            const BookingThreeStepHeader(activeStep: 2),

            // Scrollable Content
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: ScreenUtil.maxContentWidth,
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: (16).w,
                      vertical: (10).h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card 1: Vehicle + Route Summary Card
                        BookingVehicleSummaryCard(
                          vehicleTitle: vehicleName,
                          vehicleImage: vehicleImg,
                          vehicleSpecs: vehicleInfo,
                          vehicle: bookingProvider.vehicle,
                          approxKm: bookingProvider.approxKm,
                          routeSummary: routeSummary,
                          dateSummary: dateSummary,
                          passengerSummary: paxSummary,
                        ),

                        SizedBox(height: (14).h),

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

  /// Card 2: Contact Details Form Card matching website Step 2
  Widget _buildContactDetailsCard() {
    final bookingProvider = context.watch<BookingProvider>();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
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
            'The vehicle owner will contact you about this trip.',
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              color: subTextColor,
            ),
          ),
          SizedBox(height: (16).h),

          // Booking For (optional - API 2508 list 907)
          Text(
            'Booking for (optional)',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w600,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (6).h),
          GestureDetector(
            onTap: () => _showOptionPicker(
              title: 'Booking For',
              options: _resolvedBookingForOptions,
              currentValue: bookingProvider.bookingFor,
              onSelected: (val) => context
                  .read<BookingProvider>()
                  .setOptionalContactMetadata(bookingFor: val),
            ),
            child: Container(
              key: const ValueKey('contact_booking_for_container'),
              height: (46).h,
              padding: EdgeInsets.symmetric(horizontal: (14).w),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.inputFill,
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: BookingWebsiteTheme.inputBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      bookingProvider.bookingFor ?? 'Select booking for',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (12.5).sp,
                        color: bookingProvider.bookingFor != null
                            ? darkTextColor
                            : const Color(0xFF94A3B8),
                        fontWeight: bookingProvider.bookingFor != null
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: subTextColor,
                    size: (20).sp,
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: (14).h),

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

          SizedBox(height: (14).h),

          // Boarding Address (optional)
          Text(
            'Boarding address (optional)',
            style: GoogleFonts.poppins(
              fontSize: (12.5).sp,
              fontWeight: FontWeight.w600,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (6).h),
          _buildOptionalTextField(
            fieldKey: const ValueKey('contact_address_input'),
            controller: _addressController,
            hintText: 'Door no, street, landmark',
          ),

          SizedBox(height: (14).h),

          // City & Pincode (optional)
          _buildResponsiveTwoColumn(
            first: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'City (optional)',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                _buildOptionalTextField(
                  fieldKey: const ValueKey('contact_city_input'),
                  controller: _cityController,
                  hintText: 'Enter city',
                ),
              ],
            ),
            second: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pincode (optional)',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                _buildOptionalTextField(
                  fieldKey: const ValueKey('contact_pincode_input'),
                  controller: _pincodeController,
                  hintText: '6-digit pincode',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: (14).h),

          // Alternate Contact Name & Mobile (optional)
          _buildResponsiveTwoColumn(
            first: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alternate contact name',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                _buildOptionalTextField(
                  fieldKey: const ValueKey('contact_alt_name_input'),
                  controller: _altNameController,
                  hintText: 'Contact person',
                ),
              ],
            ),
            second: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Alternate mobile',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                _buildOptionalTextField(
                  fieldKey: const ValueKey('contact_alt_mobile_input'),
                  controller: _altMobileController,
                  hintText: '10-digit mobile',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: (14).h),

          // Relation & Company (optional)
          _buildResponsiveTwoColumn(
            first: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Relation (optional)',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                GestureDetector(
                  onTap: () => _showOptionPicker(
                    title: 'Alternate Contact Relation',
                    options: _resolvedRelationOptions,
                    currentValue: bookingProvider.altRelation,
                    onSelected: (val) => context
                        .read<BookingProvider>()
                        .setOptionalContactMetadata(altRelation: val),
                  ),
                  child: Container(
                    key: const ValueKey('contact_relation_container'),
                    height: (46).h,
                    padding: EdgeInsets.symmetric(horizontal: (12).w),
                    decoration: BoxDecoration(
                      color: BookingWebsiteTheme.inputFill,
                      borderRadius: BorderRadius.circular((12).r),
                      border:
                          Border.all(color: BookingWebsiteTheme.inputBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            bookingProvider.altRelation ?? 'Select relation',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              color: bookingProvider.altRelation != null
                                  ? darkTextColor
                                  : const Color(0xFF94A3B8),
                              fontWeight: bookingProvider.altRelation != null
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: subTextColor,
                          size: (18).sp,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            second: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Company (optional)',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (6).h),
                _buildOptionalTextField(
                  fieldKey: const ValueKey('contact_company_input'),
                  controller: _companyController,
                  hintText: 'Company name',
                ),
              ],
            ),
          ),

          SizedBox(height: (14).h),

          // GSTIN (optional)
          Text(
            'GSTIN (optional)',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w600,
              color: darkTextColor,
            ),
          ),
          SizedBox(height: (6).h),
          _buildOptionalTextField(
            fieldKey: const ValueKey('contact_gstin_input'),
            controller: _gstinController,
            hintText: '15-character GSTIN',
            inputFormatters: [LengthLimitingTextInputFormatter(15)],
          ),

          SizedBox(height: (12).h),

          // WhatsApp updates opt-in
          InkWell(
            onTap: () {
              context.read<BookingProvider>().setOptionalContactMetadata(
                    whatsappUpdates: !bookingProvider.whatsappUpdates,
                  );
            },
            borderRadius: BorderRadius.circular((8).r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: (4).h),
              child: Row(
                children: [
                  SizedBox(
                    width: (22).w,
                    height: (22).w,
                    child: Checkbox(
                      key: const ValueKey('contact_whatsapp_checkbox'),
                      value: bookingProvider.whatsappUpdates,
                      activeColor: BookingWebsiteTheme.darkTeal,
                      onChanged: (val) => context
                          .read<BookingProvider>()
                          .setOptionalContactMetadata(
                            whatsappUpdates: val ?? false,
                          ),
                    ),
                  ),
                  SizedBox(width: (8).w),
                  Expanded(
                    child: Text(
                      'Send trip updates on WhatsApp',
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        fontWeight: FontWeight.w500,
                        color: darkTextColor,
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

  Widget _buildResponsiveTwoColumn({
    required Widget first,
    required Widget second,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 300) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              first,
              SizedBox(height: (12).h),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: (10).w),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _buildOptionalTextField({
    required Key fieldKey,
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final radius = BorderRadius.circular((12).r);
    return TextField(
      key: fieldKey,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: (_) => _syncOptionalMetadata(),
      style: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        color: darkTextColor,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(
          fontSize: (12).sp,
          color: const Color(0xFF94A3B8),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: (12).w,
          vertical: (11).h,
        ),
        border: FormValidationHelper.inputBorder(
          borderRadius: radius,
          hasError: false,
          normalColor: BookingWebsiteTheme.inputBorder,
        ),
        enabledBorder: FormValidationHelper.inputBorder(
          borderRadius: radius,
          hasError: false,
          normalColor: BookingWebsiteTheme.inputBorder,
        ),
        focusedBorder: FormValidationHelper.inputBorder(
          borderRadius: radius,
          hasError: false,
          normalColor: BookingWebsiteTheme.darkTeal,
          normalWidth: 1.4,
        ),
        filled: true,
        fillColor: BookingWebsiteTheme.inputFill,
      ),
    );
  }

  /// Bottom Sticky Action Bar: [← Back] [Confirm Booking]
  Widget _buildBottomActionBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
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
          child: Row(
            children: [
              // Back Button
              Expanded(
                flex: 4,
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
                    onPressed: () {
                      _syncOptionalMetadata();
                      Navigator.of(context).maybePop();
                    },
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
                          SizedBox(width: (5).w),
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
              // Confirm Booking Button (Lime CTA matching website)
              Expanded(
                flex: 6,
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
                    onPressed: _onConfirmBooking,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Confirm Booking',
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: BookingWebsiteTheme.darkTeal,
                            ),
                          ),
                          SizedBox(width: (6).w),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: (17).sp,
                            color: BookingWebsiteTheme.darkTeal,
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
      ),
    );
  }
}
