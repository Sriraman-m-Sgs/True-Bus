import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/contact_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/widgets/booking_flow_chrome.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

class BookingScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final String? vehicleId;
  final CustomerVehicleModel? vehicle;
  final String? vehicleTitle;
  final String? vehicleImage;
  final String? vehicleSpecs;

  const BookingScreen({
    super.key,
    this.onBack,
    this.vehicleId,
    this.vehicle,
    this.vehicleTitle,
    this.vehicleImage,
    this.vehicleSpecs,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  // Brand Colors aligned with website booking experience
  static const Color cyanBrand = BookingWebsiteTheme.darkTeal;
  static const Color cyanBrandDark = BookingWebsiteTheme.tealAccent;
  static const Color darkTextColor = BookingWebsiteTheme.darkTeal;
  static const Color subTextColor = BookingWebsiteTheme.mutedText;

  // Form Controllers
  final TextEditingController _pickupController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _passengersController = TextEditingController();
  final TextEditingController _approxKmController = TextEditingController();
  final TextEditingController _requirementsController = TextEditingController();

  final List<String> _tripPurposes = [
    'Family Trip',
    'Corporate Team',
    'Temple Tours',
    'College Trips',
    'Wedding & Event',
    'Weekend Getaway',
  ];

  @override
  void initState() {
    super.initState();
    final initialProvider = context.read<BookingProvider>();
    if (initialProvider.pickupLocation.isNotEmpty) {
      _pickupController.text = initialProvider.pickupLocation;
    }
    if (initialProvider.destinationLocation.isNotEmpty) {
      _destinationController.text = initialProvider.destinationLocation;
    }
    if (initialProvider.passengerCount.isNotEmpty) {
      _passengersController.text = initialProvider.passengerCount;
    }
    if (initialProvider.approxKm.isNotEmpty) {
      _approxKmController.text = initialProvider.approxKm;
    }
    if (initialProvider.specialRequirements.isNotEmpty) {
      _requirementsController.text = initialProvider.specialRequirements;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bookingProvider = context.read<BookingProvider>();
      bookingProvider.clearTripValidation();
      bookingProvider.setVehicleDetails(
        vehicleId: widget.vehicleId ?? bookingProvider.vehicleId,
        vehicle: widget.vehicle ?? bookingProvider.vehicle,
        title: widget.vehicleTitle ?? bookingProvider.vehicleTitle,
        image: widget.vehicleImage ?? bookingProvider.vehicleImage,
        specs: widget.vehicleSpecs ?? bookingProvider.vehicleSpecs,
      );
      bookingProvider.ensureDropdownOptionsLoaded();
    });
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _passengersController.dispose();
    _approxKmController.dispose();
    _requirementsController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({required bool isDeparture}) async {
    final bookingProvider = context.read<BookingProvider>();
    final DateTime today = BookingProvider.todayDateOnly;
    final DateTime? depart = bookingProvider.departureDate;
    final DateTime minDate = isDeparture
        ? today
        : ((depart != null && !BookingProvider.isPastDate(depart))
            ? DateTime(depart.year, depart.month, depart.day)
            : today);
    final DateTime rawInitial = isDeparture
        ? (depart ?? today.add(const Duration(days: 1)))
        : (bookingProvider.returnDate ??
            depart?.add(const Duration(days: 2)) ??
            minDate.add(const Duration(days: 2)));
    final DateTime lastDate = today.add(const Duration(days: 365));
    final DateTime clampedInitial =
        BookingProvider.clampSelectableDate(rawInitial, minDate);
    final DateTime initial =
        clampedInitial.isAfter(lastDate) ? lastDate : clampedInitial;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkTextColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      if (isDeparture) {
        bookingProvider.setDepartureDate(picked);
      } else {
        bookingProvider.setReturnDate(picked);
      }
    }
  }

  Future<void> _selectTime({bool isEndTime = false}) async {
    final bookingProvider = context.read<BookingProvider>();
    final TimeOfDay initial = isEndTime
        ? (bookingProvider.endTime ?? const TimeOfDay(hour: 18, minute: 0))
        : (bookingProvider.pickupTime ?? const TimeOfDay(hour: 6, minute: 0));

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkTextColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      final departDate = bookingProvider.departureDate;
      if (departDate != null &&
          BookingProvider.isPastTimeForDate(departDate, picked)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEndTime
                  ? 'End time cannot be in the past for today.'
                  : 'Pickup time cannot be in the past for today.',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
            ),
            backgroundColor: FormValidationHelper.errorBorderColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (isEndTime) {
        final pickup = bookingProvider.pickupTime;
        if (pickup != null &&
            (picked.hour * 60 + picked.minute) <=
                (pickup.hour * 60 + pickup.minute)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'End time must be later than start time.',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
              ),
              backgroundColor: FormValidationHelper.errorBorderColor,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        bookingProvider.setEndTime(picked);
      } else {
        bookingProvider.setPickupTime(picked);
      }
    }
  }

  String _seatCapacityHelperText(BuildContext context) {
    final int? capacity = widget.vehicle?.seatingCapacity ??
        context.read<BookingProvider>().vehicle?.seatingCapacity;
    if (capacity == null || capacity <= 0) return '';
    return 'This bus accommodates up to $capacity passengers.';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'DD / MM / YYYY';
    return '${date.day.toString().padLeft(2, '0')} / ${date.month.toString().padLeft(2, '0')} / ${date.year}';
  }

  String _formatTime(TimeOfDay? time) {
    if (time == null) return 'Select time';
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  List<String> get _resolvedTripPurposes {
    final remote = OwnerListingDropdownConfig.tripPurposeEntries;
    if (remote.isNotEmpty) {
      return remote.map((e) => e.label).toList(growable: false);
    }
    return _tripPurposes;
  }

  void _showPurposePicker() {
    final purposes = _resolvedTripPurposes;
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
                Center(
                  child: Container(
                    width: (40).w,
                    height: (4).h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDDDDD),
                      borderRadius: BorderRadius.circular((2).r),
                    ),
                  ),
                ),
                SizedBox(height: (12).h),
                Text(
                  'Select Trip Purpose',
                  style: GoogleFonts.poppins(
                    fontSize: (16).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (10).h),
                ...purposes.map((purpose) {
                  final selectedPurpose =
                      context.read<BookingProvider>().selectedTripPurpose;
                  final isSelected = selectedPurpose == purpose;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      purpose,
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? cyanBrandDark : darkTextColor,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_circle_rounded,
                            color: BookingWebsiteTheme.darkTeal,
                          )
                        : null,
                    onTap: () {
                      context.read<BookingProvider>().setTripPurpose(purpose);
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

  void _onSaveAndNext() {
    final bookingProvider = context.read<BookingProvider>();
    final isValid = bookingProvider.validateAndSaveTripDetails(
      vehicleId: widget.vehicleId,
      vehicle: widget.vehicle,
      vehicleTitle: widget.vehicleTitle,
      vehicleImage: widget.vehicleImage,
      vehicleSpecs: widget.vehicleSpecs,
      pickupLocation: _pickupController.text,
      destinationLocation: _destinationController.text,
      passengerCount: _passengersController.text,
      approxKm: _approxKmController.text,
      specialRequirements: _requirementsController.text,
    );
    if (!isValid) {
      final message = bookingProvider.tripErrorMessage ??
          'Please fill in all required trip details (*).';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: FormValidationHelper.errorBorderColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ContactDetailsScreen(
          vehicleTitle: widget.vehicleTitle,
          vehicleImage: widget.vehicleImage,
          vehicleSpecs: widget.vehicleSpecs,
          tripType: bookingProvider.tripType,
          pickupLocation: _pickupController.text,
          destinationLocation: _destinationController.text,
          departureDate: bookingProvider.departureDate,
          returnDate: bookingProvider.returnDate,
          pickupTime: bookingProvider.pickupTime,
          passengerCount: _passengersController.text,
          specialRequirements: _requirementsController.text,
          tripPurpose: bookingProvider.selectedTripPurpose,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    final bookingProvider = context.watch<BookingProvider>();
    final String vehicleName = widget.vehicleTitle ??
        bookingProvider.vehicleTitle ??
        'Luxury Tourist Bus';
    final String vehicleImg = widget.vehicleImage ??
        bookingProvider.vehicleImage ??
        'Assets/traveller_module/home_assets/bus_example_image_1.png';
    final String vehicleInfo = widget.vehicleSpecs ??
        bookingProvider.vehicleSpecs ??
        '49 Seater · 2 + 2 Pushback';

    return Scaffold(
      backgroundColor: BookingWebsiteTheme.scaffoldBg(context),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar: Back Arrow + "Booking"
            _buildTopAppBar(),

            // 3-Step Website Progress Indicator
            const BookingThreeStepHeader(activeStep: 1),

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
                        // Card 1: Vehicle & Estimated Fare Summary Card
                        BookingVehicleSummaryCard(
                          vehicleTitle: vehicleName,
                          vehicleImage: vehicleImg,
                          vehicleSpecs: vehicleInfo,
                          vehicle: widget.vehicle ?? bookingProvider.vehicle,
                          approxKm: bookingProvider.approxKm,
                        ),

                        SizedBox(height: (14).h),

                        // Card 2: "Trip details"
                        _buildTripDetailsCard(),

                        if (bookingProvider.tripErrorMessage != null) ...[
                          SizedBox(height: (8).h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: (4).w),
                            child: Text(
                              bookingProvider.tripErrorMessage!,
                              style: GoogleFonts.poppins(
                                fontSize: (11.5).sp,
                                color: FormValidationHelper.errorBorderColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],

                        SizedBox(height: (16).h),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Sticky "Save and Next" CTA Button
            _buildBottomCtaButton(),
          ],
        ),
      ),
    );
  }

  /// Top App Bar matching screenshot
  Widget _buildTopAppBar() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (8).h),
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

  /// Card 2: Trip Details Form matching website Step 1 design
  Widget _buildTripDetailsCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((16).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: route icon + "Trip details"
          Row(
            children: [
              Image.asset(
                'Assets/traveller_module/images/route_icon_1.png',
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                color: BookingWebsiteTheme.darkTeal,
                errorBuilder: (_, error, stackTrace) => const Icon(
                  Icons.route_outlined,
                  size: 18,
                  color: BookingWebsiteTheme.darkTeal,
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Trip details',
                  style: GoogleFonts.poppins(
                    fontSize: (16.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (3).h),
          Text(
            'Tell us where and when you want to travel. You pay 20% advance only after owner approval.',
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              fontWeight: FontWeight.w400,
              color: subTextColor,
              height: 1.35,
            ),
          ),

          SizedBox(height: (14).h),

          // 1. Trip type *
          _buildFieldLabel('Trip type', isRequired: true),
          SizedBox(height: (6).h),
          _buildTripTypeSelector(),

          SizedBox(height: (14).h),

          // 2. Pickup city / location * with "View Map" trailing action
          _buildFieldLabel('Pickup city / location', isRequired: true),
          SizedBox(height: (6).h),
          _buildPickupField(),

          SizedBox(height: (14).h),

          // 3. Destination *
          _buildFieldLabel('Destination', isRequired: true),
          SizedBox(height: (6).h),
          _buildDestinationField(),

          SizedBox(height: (14).h),

          // 4. Mode-specific Date, Time & Passenger Fields
          ..._buildModeSpecificFields(),

          SizedBox(height: (14).h),

          // 5. Estimated Distance (km) for API 2519 backend fare calculation
          _buildFieldLabel('Estimated distance (km)', isRequired: true),
          SizedBox(height: (6).h),
          Container(
            key: const ValueKey('booking_approx_km_container'),
            height: (44).h,
            padding: EdgeInsets.symmetric(horizontal: (10).w),
            decoration: BoxDecoration(
              color: BookingWebsiteTheme.inputFill,
              borderRadius: BorderRadius.circular((12).r),
              border: FormValidationHelper.containerBorder(hasError: false),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.speed_outlined,
                  size: (16).sp,
                  color: cyanBrand,
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: TextField(
                    key: const ValueKey('booking_approx_km_input'),
                    controller: _approxKmController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (value) =>
                        context.read<BookingProvider>().setApproxKm(value),
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                    decoration: AppTheme.borderlessDecoration(
                      hintText: 'e.g. 250',
                      hintStyle: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        color: subTextColor,
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: (14).h),

          // 6. Trip purpose (optional)
          _buildFieldLabel('Trip purpose (optional)', isRequired: false),
          SizedBox(height: (6).h),
          GestureDetector(
            onTap: _showPurposePicker,
            child: Container(
              key: const ValueKey('booking_trip_purpose_container'),
              height: (44).h,
              padding: EdgeInsets.symmetric(horizontal: (12).w),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.inputFill,
                borderRadius: BorderRadius.circular((12).r),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        final selectedTripPurpose = context
                            .watch<BookingProvider>()
                            .selectedTripPurpose;
                        return Text(
                          selectedTripPurpose ?? 'Select trip purpose',
                          style: GoogleFonts.poppins(
                            fontSize: (12.5).sp,
                            color: selectedTripPurpose != null
                                ? darkTextColor
                                : subTextColor,
                            fontWeight: selectedTripPurpose != null
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        );
                      },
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

          // 7. Additional requirements (optional)
          _buildFieldLabel('Additional requirements (optional)',
              isRequired: false),
          SizedBox(height: (6).h),
          Container(
            key: const ValueKey('booking_requirements_container'),
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((12).r),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: TextField(
              controller: _requirementsController,
              minLines: 3,
              maxLines: 4,
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: darkTextColor,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText:
                    'Pickup address, route stops, luggage or any special requests...',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  color: const Color(0xFF94A3B8),
                  height: 1.35,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, {required bool isRequired}) {
    return Text.rich(
      TextSpan(
        text: label,
        style: GoogleFonts.poppins(
          fontSize: (11.5).sp,
          fontWeight: FontWeight.w600,
          color: darkTextColor,
        ),
        children: isRequired
            ? [
                TextSpan(
                  text: ' *',
                  style: GoogleFonts.poppins(
                    color: const Color(0xFFEF4444),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]
            : [],
      ),
    );
  }

  static const List<String> _offlineFallbackTripTypes = [
    'Round trip',
    'One way',
    'Local trip',
  ];

  /// Trip type segmented / responsive selector backed by API `2508` list `905`.
  Widget _buildTripTypeSelector() {
    final bookingProvider = context.watch<BookingProvider>();
    final remoteEntries = OwnerListingDropdownConfig.tripTypeEntries;
    final List<String> options = remoteEntries.isNotEmpty
        ? remoteEntries.map((e) => e.label).toList(growable: false)
        : _offlineFallbackTripTypes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bookingProvider.isDropdownLoading && remoteEntries.isEmpty) ...[
          Container(
            key: const ValueKey('booking_trip_type_loading'),
            margin: EdgeInsets.only(bottom: (6).h),
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (6).h),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular((8).r),
              border: Border.all(color: const Color(0xFF99F6E4)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: (12).w,
                  height: (12).w,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2,
                    color: BookingWebsiteTheme.darkTeal,
                  ),
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: Text(
                    'Loading trip types from server...',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      color: darkTextColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (bookingProvider.dropdownError != null &&
            remoteEntries.isEmpty) ...[
          Container(
            key: const ValueKey('booking_trip_type_error_banner'),
            margin: EdgeInsets.only(bottom: (6).h),
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (6).h),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular((8).r),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: (14).sp,
                  color: const Color(0xFFDC2626),
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    'Trip options unavailable offline. Retry before submitting.',
                    style: GoogleFonts.poppins(
                      fontSize: (10).sp,
                      color: const Color(0xFF991B1B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('booking_trip_type_retry_button'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: (8).w),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => bookingProvider.ensureDropdownOptionsLoaded(
                    forceRefresh: true,
                  ),
                  child: Text(
                    'Retry',
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF007A87),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (options.length <= 3)
          Container(
            height: (40).h,
            padding: EdgeInsets.all((3).w),
            decoration: BoxDecoration(
              color: const Color(0xFFEEFAF8),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Row(
              children: options
                  .map((label) => Expanded(child: _buildTripTypePill(label)))
                  .toList(growable: false),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: EdgeInsets.all((4).w),
            decoration: BoxDecoration(
              color: const Color(0xFFEEFAF8),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double itemWidth =
                    ((constraints.maxWidth - (6).w) / 2).clamp(110.0, 260.0);
                return Wrap(
                  spacing: (6).w,
                  runSpacing: (6).h,
                  children: options
                      .map(
                        (label) => SizedBox(
                          width: itemWidth,
                          height: (36).h,
                          child: _buildTripTypePill(label),
                        ),
                      )
                      .toList(growable: false),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildTripTypePill(String title) {
    final bool isSelected = BookingProvider.isTripTypeSelected(
      context.watch<BookingProvider>().tripType,
      title,
    );

    return GestureDetector(
      key: ValueKey('booking_trip_type_${title.toLowerCase()}'),
      onTap: () => context.read<BookingProvider>().setTripType(title),
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular((8).r),
          border: Border.all(
            color:
                isSelected ? BookingWebsiteTheme.darkTeal : Colors.transparent,
            width: 1.4,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: (4).r,
                    offset: Offset(0, (1).h),
                  ),
                ]
              : null,
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: (6).w),
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? BookingWebsiteTheme.darkTeal
                      : BookingWebsiteTheme.mutedText,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Dynamic fields across modes: One Way, Local / Hourly, Round Trip, and Outstation
  List<Widget> _buildModeSpecificFields() {
    final bookingProvider = context.watch<BookingProvider>();
    final tripType = bookingProvider.tripType;
    final departureDate = bookingProvider.departureDate;
    final pickupTime = bookingProvider.pickupTime;
    final endTime = bookingProvider.endTime;
    final returnDate = bookingProvider.returnDate;
    final invalidFields = bookingProvider.tripInvalidFields;

    if (BookingProvider.isOneWayTripLabel(tripType)) {
      return [
        // Departure date (Full width)
        _buildFieldLabel('Departure date', isRequired: true),
        SizedBox(height: (6).h),
        GestureDetector(
          onTap: () => _selectDate(isDeparture: true),
          child: _buildSelectorBox(
            containerKey: const ValueKey('booking_departure_date_container'),
            icon: Icons.calendar_today_outlined,
            assetIcon: 'Assets/traveller_module/images/date_icon_2.png',
            text: _formatDate(departureDate),
            hasError: invalidFields.contains('departure_date'),
          ),
        ),

        SizedBox(height: (14).h),

        // Pickup time & Passengers (2-Column Grid)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Pickup time', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectTime(isEndTime: false),
                    child: _buildSelectorBox(
                      containerKey: const ValueKey('booking_pickup_time_container'),
                      icon: Icons.access_time_rounded,
                      text: _formatTime(pickupTime),
                      hasError: invalidFields.contains('pickup_time'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Passengers', isRequired: true),
                  SizedBox(height: (6).h),
                  _buildPassengersField(),
                ],
              ),
            ),
          ],
        ),

        if (_seatCapacityHelperText(context).isNotEmpty) ...[
          SizedBox(height: (4).h),
          Text(
            _seatCapacityHelperText(context),
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF94A3B8),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ];
    } else if (BookingProvider.isLocalTripLabel(tripType)) {
      return [
        // Departure date (Full width)
        _buildFieldLabel('Departure date', isRequired: true),
        SizedBox(height: (6).h),
        GestureDetector(
          onTap: () => _selectDate(isDeparture: true),
          child: _buildSelectorBox(
            containerKey: const ValueKey('booking_departure_date_container'),
            icon: Icons.calendar_today_outlined,
            assetIcon: 'Assets/traveller_module/images/date_icon_2.png',
            text: _formatDate(departureDate),
            hasError: invalidFields.contains('departure_date'),
          ),
        ),

        SizedBox(height: (14).h),

        // Start time & End time (2-Column Grid)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Start time', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectTime(isEndTime: false),
                    child: _buildSelectorBox(
                      containerKey: const ValueKey('booking_pickup_time_container'),
                      icon: Icons.access_time_rounded,
                      text: _formatTime(pickupTime),
                      hasError: invalidFields.contains('pickup_time'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('End time', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectTime(isEndTime: true),
                    child: _buildSelectorBox(
                      containerKey: const ValueKey('booking_end_time_container'),
                      icon: Icons.access_time_rounded,
                      text: _formatTime(endTime),
                      hasError: invalidFields.contains('end_time'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        SizedBox(height: (14).h),

        // Passengers (Full width)
        _buildFieldLabel('Passengers', isRequired: true),
        SizedBox(height: (6).h),
        _buildPassengersField(),

        if (_seatCapacityHelperText(context).isNotEmpty) ...[
          SizedBox(height: (4).h),
          Text(
            _seatCapacityHelperText(context),
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF94A3B8),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ];
    } else {
      // Default: 'Round trip'
      return [
        // Departure Date & Pickup Time (2-Column Grid)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Departure date', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectDate(isDeparture: true),
                    child: _buildSelectorBox(
                      containerKey:
                          const ValueKey('booking_departure_date_container'),
                      icon: Icons.calendar_today_outlined,
                      assetIcon:
                          'Assets/traveller_module/images/date_icon_2.png',
                      text: _formatDate(departureDate),
                      hasError: invalidFields.contains('departure_date'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Pickup time', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectTime(isEndTime: false),
                    child: _buildSelectorBox(
                      containerKey:
                          const ValueKey('booking_pickup_time_container'),
                      icon: Icons.access_time_rounded,
                      text: _formatTime(pickupTime),
                      hasError: invalidFields.contains('pickup_time'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        SizedBox(height: (14).h),

        // Return Date & Passengers (2-Column Grid)
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Return date', isRequired: true),
                  SizedBox(height: (6).h),
                  GestureDetector(
                    onTap: () => _selectDate(isDeparture: false),
                    child: _buildSelectorBox(
                      containerKey:
                          const ValueKey('booking_return_date_container'),
                      icon: Icons.calendar_today_outlined,
                      assetIcon:
                          'Assets/traveller_module/images/date_icon_2.png',
                      text: _formatDate(returnDate),
                      hasError: invalidFields.contains('return_date'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: (12).w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFieldLabel('Passengers', isRequired: true),
                  SizedBox(height: (6).h),
                  _buildPassengersField(),
                ],
              ),
            ),
          ],
        ),

        if (_seatCapacityHelperText(context).isNotEmpty) ...[
          SizedBox(height: (4).h),
          Text(
            _seatCapacityHelperText(context),
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF94A3B8),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ];
    }
  }

  Widget _buildPickupField() {
    final hasError = context
        .watch<BookingProvider>()
        .tripInvalidFields
        .contains('pickup');
    return Container(
      key: const ValueKey('booking_pickup_container'),
      height: (44).h,
      padding: EdgeInsets.symmetric(horizontal: (12).w),
      decoration: BoxDecoration(
        color: BookingWebsiteTheme.inputFill,
        borderRadius: BorderRadius.circular((12).r),
        border: FormValidationHelper.containerBorder(hasError: hasError),
      ),
      child: Row(
        children: [
          Icon(
            Icons.location_on_outlined,
            color: cyanBrand,
            size: (18).sp,
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: TextField(
              controller: _pickupController,
              onChanged: (_) => _syncDraftToProvider(),
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: darkTextColor,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText: 'Enter pickup location',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: subTextColor,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          // "View Map" trailing action with map_icon_1.png
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Map location picker opened.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'Assets/traveller_module/images/map_icon_1.png',
                  width: (15).w,
                  height: (15).w,
                  fit: BoxFit.contain,
                  color: cyanBrand,
                  errorBuilder: (_, error, stackTrace) => const Icon(
                    Icons.map_outlined,
                    size: 15,
                    color: cyanBrand,
                  ),
                ),
                SizedBox(width: (4).w),
                Text(
                  'View Map',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w600,
                    color: cyanBrand,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDestinationField() {
    final hasError = context
        .watch<BookingProvider>()
        .tripInvalidFields
        .contains('destination');
    return Container(
      key: const ValueKey('booking_destination_container'),
      height: (44).h,
      padding: EdgeInsets.symmetric(horizontal: (12).w),
      decoration: BoxDecoration(
        color: BookingWebsiteTheme.inputFill,
        borderRadius: BorderRadius.circular((12).r),
        border: FormValidationHelper.containerBorder(hasError: hasError),
      ),
      child: Row(
        children: [
          Icon(
            Icons.explore_outlined,
            color: cyanBrand,
            size: (18).sp,
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: TextField(
              controller: _destinationController,
              onChanged: (_) => _syncDraftToProvider(),
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: darkTextColor,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText: 'Where are you travelling to?',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: subTextColor,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorBox({
    Key? containerKey,
    required IconData icon,
    String? assetIcon,
    required String text,
    bool hasError = false,
  }) {
    return Container(
      key: containerKey,
      height: (44).h,
      padding: EdgeInsets.symmetric(horizontal: (10).w),
      decoration: BoxDecoration(
        color: BookingWebsiteTheme.inputFill,
        borderRadius: BorderRadius.circular((12).r),
        border: FormValidationHelper.containerBorder(hasError: hasError),
      ),
      child: Row(
        children: [
          if (assetIcon != null)
            Image.asset(
              assetIcon,
              width: (15).w,
              height: (15).w,
              fit: BoxFit.contain,
              color: cyanBrand,
              errorBuilder: (_, error, stackTrace) => Icon(
                icon,
                size: (16).sp,
                color: cyanBrand,
              ),
            )
          else
            Icon(
              icon,
              size: (16).sp,
              color: cyanBrand,
            ),
          SizedBox(width: (6).w),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: text.contains('DD') || text.contains('Select')
                    ? subTextColor
                    : darkTextColor,
                fontWeight: text.contains('DD') || text.contains('Select')
                    ? FontWeight.w400
                    : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPassengersField() {
    final hasError = context
        .watch<BookingProvider>()
        .tripInvalidFields
        .contains('passengers');
    return Container(
      key: const ValueKey('booking_passengers_container'),
      height: (44).h,
      padding: EdgeInsets.symmetric(horizontal: (10).w),
      decoration: BoxDecoration(
        color: BookingWebsiteTheme.inputFill,
        borderRadius: BorderRadius.circular((12).r),
        border: FormValidationHelper.containerBorder(hasError: hasError),
      ),
      child: Row(
        children: [
          Image.asset(
            'Assets/traveller_module/images/person_icon_3.png',
            width: (16).w,
            height: (16).w,
            fit: BoxFit.contain,
            color: cyanBrand,
            errorBuilder: (_, error, stackTrace) => const Icon(
              Icons.people_outline_rounded,
              size: 16,
              color: cyanBrand,
            ),
          ),
          SizedBox(width: (6).w),
          Expanded(
            child: TextField(
              controller: _passengersController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _syncDraftToProvider(),
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                fontWeight: FontWeight.w600,
                color: darkTextColor,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText: 'e.g. 40',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  color: subTextColor,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _syncDraftToProvider() {
    context.read<BookingProvider>().saveTripDetails(
          pickupLocation: _pickupController.text,
          destinationLocation: _destinationController.text,
          passengerCount: _passengersController.text,
          approxKm: _approxKmController.text,
          specialRequirements: _requirementsController.text,
        );
  }

  /// Sticky Bottom "Save and Next" CTA Button (lime-green matching website)
  Widget _buildBottomCtaButton() {
    return Container(
      width: double.infinity,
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
          child: SizedBox(
            width: double.infinity,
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
              onPressed: _onSaveAndNext,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'Save and Next',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (14.5).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.darkTeal,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                  SizedBox(width: (8).w),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: (18).sp,
                    color: BookingWebsiteTheme.darkTeal,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

