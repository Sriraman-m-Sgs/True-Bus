import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Manage Slots Screen matching Figma "Android Large - 24"
/// Allows vehicle owners to configure date/time availability slots for their fleet.
class OwnerManageSlotsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const OwnerManageSlotsScreen({
    super.key,
    this.onBack,
  });

  @override
  State<OwnerManageSlotsScreen> createState() => _OwnerManageSlotsScreenState();
}

class _OwnerManageSlotsScreenState extends State<OwnerManageSlotsScreen> {
  // Brand color palette
  static const Color darkText = Color(0xFF1E293B);
  static const Color subText = Color(0xFF64748B);
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cardBorder = Color(0xFFE2E8F0);

  final TextEditingController _noteController = TextEditingController();
  Set<String> _invalidSlotFields = <String>{};

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _applyTimeSlotsToDateSlots() {
    final slotProvider = context.read<OwnerSlotProvider>();
    final Set<String> nextInvalid = <String>{};
    String? errorMsg;

    if (slotProvider.toDate.isBefore(slotProvider.fromDate)) {
      nextInvalid.add('to_date');
      errorMsg ??= 'To Date must be on or after From Date.';
    }
    final startMinutes =
        slotProvider.startTime.hour * 60 + slotProvider.startTime.minute;
    final endMinutes =
        slotProvider.endTime.hour * 60 + slotProvider.endTime.minute;
    if (endMinutes <= startMinutes) {
      nextInvalid.add('end_time');
      errorMsg ??= 'End Time must be later than Start Time.';
    }

    setState(() {
      _invalidSlotFields = nextInvalid;
    });
    if (nextInvalid.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            errorMsg!,
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: FormValidationHelper.errorBorderColor,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final message = slotProvider.applyTimeSlotsToDateSlots();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
        ),
        backgroundColor: const Color(0xFF059669),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final selectedTab = context.select<OwnerSlotProvider, int>(
      (provider) => provider.selectedTab,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: Theme.of(context).colorScheme.onSurface,
            size: (22).sp,
          ),
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.canPop(context)) {
              Navigator.of(context).pop();
            }
          },
        ),
        title: Text(
          'Manage Slots',
          style: GoogleFonts.poppins(
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
        centerTitle: false,
        actions: [
          TextButton.icon(
            key: const ValueKey('slots_view_bookings_button'),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const OwnerBookingsScreen(
                    showBottomNav: false,
                  ),
                ),
              );
            },
            icon: Icon(
              Icons.event_note_outlined,
              size: (16).sp,
              color: cyanBrand,
            ),
            label: Text(
              'Bookings',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: FontWeight.w600,
                color: cyanBrand,
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: (16).w,
              vertical: (10).h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subtitle
                Text(
                  'Set your vehicle availability slots for bookings.',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    fontWeight: FontWeight.w400,
                    color: subText,
                  ),
                ),
                SizedBox(height: (20).h),

                // Segmented Tab Pills: Date Slots vs Time Slots
                _buildTabSelector(),
                SizedBox(height: (22).h),

                if (selectedTab == 0)
                  ..._buildDateSlotsContent()
                else
                  ..._buildTimeSlotsContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // DATE SLOTS CONTENT (Android Large - 24)
  // ===========================================================================
  List<Widget> _buildDateSlotsContent() {
    final slotProvider = context.watch<OwnerSlotProvider>();
    final vehicleStatus = slotProvider.vehicleStatus;
    final vehicleSlotDetails = slotProvider.vehicleSlotDetails;
    final currentMonth = slotProvider.currentMonth;
    final selectedDay = slotProvider.selectedDay;

    final displayedVehicles = slotProvider.vehicles.where((v) {
      final reg = v['regNumber'] as String;
      return reg == 'TN 38 AB 4567' ||
          reg == 'TN 37 CD 7788' ||
          (vehicleSlotDetails[reg]?.isNotEmpty ?? false);
    }).toList(growable: false);
    final activeCount = displayedVehicles.length;

    return [
      // Calendar Card
      _buildCalendarCard(),
      SizedBox(height: (26).h),

      // Vehicles Header with Active Pill Badge
      Row(
        children: [
          Flexible(
            child: Text(
              'Vehicle-wise Slots',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (14).sp,
                fontWeight: FontWeight.w700,
                color: darkText,
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Container(
            padding:
                EdgeInsets.symmetric(horizontal: (8).w, vertical: (2).h),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Text(
              '$activeCount Active',
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0284C7),
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: (16).h),

      for (int i = 0; i < displayedVehicles.length; i++) ...[
        if (i > 0) SizedBox(height: (16).h),
        Builder(
          builder: (context) {
            final v = displayedVehicles[i];
            final reg = v['regNumber'] as String;
            final defaultStatus = reg == 'TN 37 CD 7788'
                ? 'Partial Slots'
                : 'Slots Added';
            final status = vehicleStatus[reg] ?? defaultStatus;
            final dotColor = status == 'Blocked'
                ? const Color(0xFFEF4444)
                : (status == 'Partial Slots'
                    ? const Color(0xFFEAB308)
                    : const Color(0xFF22C55E));
            return _buildVehicleSlotCard(
              regNumber: reg,
              vehicleSpecs: v['shortSpecs'] as String,
              statusText: status,
              dotColor: dotColor,
              statusColor: const Color(0xFF0284C7),
              statusBgColor: const Color(0xFFE0F2FE),
              imageAsset: v['image'] as String,
              slotDetails: vehicleSlotDetails[reg],
            );
          },
        ),
      ],
      SizedBox(height: (26).h),

      // Button 1: "+ Add / Edit Slots"
      SizedBox(
        width: double.infinity,
        height: (48).h,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: cyanBrand,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((14).r),
            ),
          ),
          onPressed: () {
            _showSelectVehicleModal(isFromAddEdit: true);
          },
          icon: Icon(
            Icons.add_circle_outline_rounded,
            color: Colors.white,
            size: (18).sp,
          ),
          label: Text(
            '+ Add / Edit Slots',
            style: GoogleFonts.poppins(
              fontSize: (13).sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
      SizedBox(height: (16).h),

      // Button 2: "Save Slots"
      Container(
        width: double.infinity,
        height: (48).h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF00CED1),
              Color(0xFF007A8A),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular((14).r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF007A8A).withValues(alpha: 0.25),
              blurRadius: (8).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((14).r),
            ),
          ),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Slots saved successfully for ${OwnerSlotProvider.monthNames[currentMonth.month - 1]} $selectedDay, ${currentMonth.year}!',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
                backgroundColor: const Color(0xFF059669),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: Text(
            'Save Slots',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),

      // Bottom clearance for bottom navigation bar
      SizedBox(height: (120).h),
    ];
  }

  // ===========================================================================
  // TIME SLOTS CONTENT (Android Large - 25)
  // ===========================================================================
  List<Widget> _buildTimeSlotsContent() {
    final slotProvider = context.watch<OwnerSlotProvider>();
    final vehicles = slotProvider.vehicles;
    final selectedVehicleIndex = slotProvider.selectedVehicleIndex;
    final fromDate = slotProvider.fromDate;
    final toDate = slotProvider.toDate;
    final availabilityIndex = slotProvider.availabilityIndex;
    final startTime = slotProvider.startTime;
    final endTime = slotProvider.endTime;
    final selectedTripType = slotProvider.selectedTripType;

    return [
      // 1. Vehicle Selector Card (Selected vehicle with "Switch ▾")
      Container(
        padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F7FF),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(
            color: const Color(0xFFBAE6FD).withValues(alpha: 0.5),
            width: 1.0,
          ),
        ),
        child: Row(
          children: [
            // Vehicle Thumbnail
            Container(
              width: (58).w,
              height: (50).h,
              padding: EdgeInsets.all((3).w),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular((12).r),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular((8).r),
                child: Image.asset(
                  vehicles[selectedVehicleIndex]['image']! as String,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            SizedBox(width: (12).w),

            // Vehicle Specs
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicles[selectedVehicleIndex]['regNumber']! as String,
                    style: GoogleFonts.poppins(
                      fontSize: (13).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (2).h),
                  Text(
                    (vehicles[selectedVehicleIndex]['shortSpecs'] ??
                        vehicles[selectedVehicleIndex]['specs']) as String,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w400,
                      color: subText,
                    ),
                  ),
                ],
              ),
            ),

            // Switch pill button
            GestureDetector(
              onTap: _showVehicleSwitcher,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (5).h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((14).r),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: (4).r,
                      offset: Offset(0, (1).h),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Switch',
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF007A8A),
                      ),
                    ),
                    SizedBox(width: (2).w),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: (16).sp,
                      color: const Color(0xFF007A8A),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: (22).h),

      // 2. Select Date Range Section
      Row(
        children: [
          Icon(
            Icons.calendar_month_outlined,
            size: (16).sp,
            color: const Color(0xFF007A8A),
          ),
          SizedBox(width: (8).w),
          Text(
            'Select Date Range',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
        ],
      ),
      SizedBox(height: (10).h),
      Row(
        children: [
          // From Date Box
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'From Date',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w500,
                    color: subText,
                  ),
                ),
                SizedBox(height: (6).h),
                GestureDetector(
                  onTap: _pickFromDate,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((12).r),
                      border: Border.all(color: cardBorder, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            OwnerSlotProvider.formatDate(fromDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                        ),
                        SizedBox(width: (4).w),
                        Icon(
                          Icons.calendar_today_outlined,
                          size: (16).sp,
                          color: const Color(0xFF007A8A),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: (12).w),

          // To Date Box
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'To Date',
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    fontWeight: FontWeight.w500,
                    color: subText,
                  ),
                ),
                SizedBox(height: (6).h),
                GestureDetector(
                  onTap: _pickToDate,
                  child: Container(
                    key: const ValueKey('slots_to_date_container'),
                    padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((12).r),
                      border: FormValidationHelper.containerBorder(
                        hasError: _invalidSlotFields.contains('to_date'),
                        normalColor: cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            OwnerSlotProvider.formatDate(toDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          ),
                        ),
                        SizedBox(width: (4).w),
                        Icon(
                          Icons.calendar_today_outlined,
                          size: (16).sp,
                          color: const Color(0xFF007A8A),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: (22).h),

      // 3. Set Availability Section (Available / Block / Booked)
      Row(
        children: [
          Icon(
            Icons.verified_outlined,
            size: (16).sp,
            color: const Color(0xFF007A8A),
          ),
          SizedBox(width: (8).w),
          Text(
            'Set Availability',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
        ],
      ),
      SizedBox(height: (10).h),
      Row(
        children: [
          // Available
          Expanded(
            child: GestureDetector(
              onTap: () =>
                  context.read<OwnerSlotProvider>().setAvailabilityIndex(0),
              child: Container(
                height: (72).h,
                decoration: BoxDecoration(
                  color: availabilityIndex == 0
                      ? const Color(0xFFDFF2FD)
                      : Colors.white,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: availabilityIndex == 0
                        ? const Color(0xFF38BDF8)
                        : cardBorder,
                    width: availabilityIndex == 0 ? 1.4 : 1.0,
                  ),
                ),
                child: Stack(
                  children: [
                    if (availabilityIndex == 0)
                      Positioned(
                        top: (6).h,
                        right: (6).w,
                        child: Container(
                          width: (6).w,
                          height: (6).w,
                          decoration: const BoxDecoration(
                            color: Color(0xFF007A8A),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            availabilityIndex == 0
                                ? Icons.check_circle_rounded
                                : Icons.check_circle_outline_rounded,
                            size: (18).sp,
                            color: availabilityIndex == 0
                                ? const Color(0xFF007A8A)
                                : subText,
                          ),
                          SizedBox(height: (5).h),
                          Text(
                            'Available',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: availabilityIndex == 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: availabilityIndex == 0
                                  ? const Color(0xFF007A8A)
                                  : darkText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: (10).w),

          // Block
          Expanded(
            child: GestureDetector(
              onTap: () =>
                  context.read<OwnerSlotProvider>().setAvailabilityIndex(1),
              child: Container(
                height: (72).h,
                decoration: BoxDecoration(
                  color: availabilityIndex == 1
                      ? const Color(0xFFFEF2F2)
                      : Colors.white,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: availabilityIndex == 1
                        ? const Color(0xFFF87171)
                        : cardBorder,
                    width: availabilityIndex == 1 ? 1.4 : 1.0,
                  ),
                ),
                child: Stack(
                  children: [
                    if (availabilityIndex == 1)
                      Positioned(
                        top: (6).h,
                        right: (6).w,
                        child: Container(
                          width: (6).w,
                          height: (6).w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.block_rounded,
                            size: (18).sp,
                            color: const Color(0xFFEF4444),
                          ),
                          SizedBox(height: (5).h),
                          Text(
                            'Block',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: availabilityIndex == 1
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: availabilityIndex == 1
                                  ? const Color(0xFFEF4444)
                                  : darkText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: (10).w),

          // Booked
          Expanded(
            child: GestureDetector(
              onTap: () =>
                  context.read<OwnerSlotProvider>().setAvailabilityIndex(2),
              child: Container(
                height: (72).h,
                decoration: BoxDecoration(
                  color: availabilityIndex == 2
                      ? const Color(0xFFFEF9C3)
                      : Colors.white,
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: availabilityIndex == 2
                        ? const Color(0xFFFACC15)
                        : cardBorder,
                    width: availabilityIndex == 2 ? 1.4 : 1.0,
                  ),
                ),
                child: Stack(
                  children: [
                    if (availabilityIndex == 2)
                      Positioned(
                        top: (6).h,
                        right: (6).w,
                        child: Container(
                          width: (6).w,
                          height: (6).w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFCA8A04),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.event_seat_outlined,
                            size: (18).sp,
                            color: availabilityIndex == 2
                                ? const Color(0xFFCA8A04)
                                : const Color(0xFF0284C7),
                          ),
                          SizedBox(height: (5).h),
                          Text(
                            'Booked',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: availabilityIndex == 2
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: availabilityIndex == 2
                                  ? const Color(0xFFCA8A04)
                                  : darkText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: (22).h),

      // 4. Time Slots Section (Start Time, End Time & "No conflict" badge)
      Row(
        children: [
          Icon(
            Icons.access_time_rounded,
            size: (16).sp,
            color: const Color(0xFF007A8A),
          ),
          SizedBox(width: (8).w),
          Text(
            'Time Slots',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          const Spacer(),
          // "No conflict" badge
          Container(
            padding: EdgeInsets.symmetric(horizontal: (8).w, vertical: (3).h),
            decoration: BoxDecoration(
              color: const Color(0xFF0D2512),
              borderRadius: BorderRadius.circular((12).r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: (12).sp,
                  color: const Color(0xFFA1C300),
                ),
                SizedBox(width: (4).w),
                Text(
                  'No conflict',
                  style: GoogleFonts.poppins(
                    fontSize: (9.5).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFA1C300),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: (10).h),
      Row(
        children: [
          // Start Time Box
          Expanded(
            child: GestureDetector(
              onTap: _pickStartTime,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F7FF),
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: const Color(0xFFBAE6FD).withValues(alpha: 0.6),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start Time',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w500,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Row(
                      children: [
                        Text(
                          OwnerSlotProvider.formatTime(startTime),
                          style: GoogleFonts.poppins(
                            fontSize: (12.5).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.access_time_rounded,
                          size: (16).sp,
                          color: const Color(0xFF007A8A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: (8).w),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: (16).sp,
              color: subText,
            ),
          ),
          // End Time Box
          Expanded(
            child: GestureDetector(
              onTap: _pickEndTime,
              child: Container(
                key: const ValueKey('slots_end_time_container'),
                padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F7FF),
                  borderRadius: BorderRadius.circular((12).r),
                  border: FormValidationHelper.containerBorder(
                    hasError: _invalidSlotFields.contains('end_time'),
                    normalColor: const Color(0xFFBAE6FD).withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'End Time',
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w500,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Row(
                      children: [
                        Text(
                          OwnerSlotProvider.formatTime(endTime),
                          style: GoogleFonts.poppins(
                            fontSize: (12.5).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.access_time_rounded,
                          size: (16).sp,
                          color: const Color(0xFF007A8A),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: (22).h),

      // 5. Slot Details (Optional) Section
      Row(
        children: [
          Icon(
            Icons.description_outlined,
            size: (16).sp,
            color: const Color(0xFF007A8A),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              'Slot Details (Optional)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (13.5).sp,
                fontWeight: FontWeight.w700,
                color: darkText,
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: (12).h),

      // Trip Type
      Text(
        'Trip Type',
        style: GoogleFonts.poppins(
          fontSize: (11).sp,
          fontWeight: FontWeight.w600,
          color: darkText,
        ),
      ),
      SizedBox(height: (6).h),
      GestureDetector(
        onTap: _showTripTypePicker,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (11).h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((12).r),
            border: Border.all(color: cardBorder, width: 1.0),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedTripType,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w500,
                    color: darkText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: (20).sp,
                color: subText,
              ),
            ],
          ),
        ),
      ),
      SizedBox(height: (14).h),

      // Note (Optional)
      Text(
        'Note (Optional)',
        style: GoogleFonts.poppins(
          fontSize: (11).sp,
          fontWeight: FontWeight.w600,
          color: darkText,
        ),
      ),
      SizedBox(height: (6).h),
      Container(
        padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (8).h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular((12).r),
          border: Border.all(color: cardBorder, width: 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TextField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 100,
              buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                color: darkText,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText: 'Add a note (e.g., maintenance, driver leave, etc.)',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (11.5).sp,
                  color: const Color(0xFF94A3B8),
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
            Text(
              '${_noteController.text.length}/100',
              style: GoogleFonts.poppins(
                fontSize: (9.5).sp,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: (26).h),

      // Save Slots Button
      Container(
        width: double.infinity,
        height: (48).h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF00CED1),
              Color(0xFF007A8A),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular((14).r),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF007A8A).withValues(alpha: 0.25),
              blurRadius: (8).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular((14).r),
            ),
          ),
          onPressed: _applyTimeSlotsToDateSlots,
          child: Text(
            'Save Slots',
            style: GoogleFonts.poppins(
              fontSize: (13.5).sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),

      // Bottom clearance
      SizedBox(height: (120).h),
    ];
  }

  // ===========================================================================
  // TIME SLOTS DIALOGS & PICKERS
  // ===========================================================================
  void _showVehicleSwitcher() {
    _showSelectVehicleModal(isFromAddEdit: false);
  }

  /// Bottom Sheet Modal: "Select Vehicle (4 Units)" matching Figma reference
  void _showSelectVehicleModal({bool isFromAddEdit = false}) {
    final slotProvider = context.read<OwnerSlotProvider>();
    final vehicles = slotProvider.vehicles;
    int tempSelectedIndex = slotProvider.selectedVehicleIndex;
    String searchQuery = '';
    String selectedCategory = 'All'; // 'All', 'Tempo Traveller', 'Mini Bus', 'Luxury Coach'
    final TextEditingController searchController = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Filter vehicles by category and search query
            final filteredVehicles = vehicles.where((v) {
              final reg = (v['regNumber'] as String).toLowerCase();
              final specs = (v['specs'] as String).toLowerCase();
              final type = v['type'] as String;
              final query = searchQuery.toLowerCase().trim();

              final matchesQuery = query.isEmpty ||
                  reg.contains(query) ||
                  specs.contains(query);

              final matchesCategory = selectedCategory == 'All' ||
                  type == selectedCategory;

              return matchesQuery && matchesCategory;
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: EdgeInsets.fromLTRB(
                (18).w,
                (14).h,
                (18).w,
                (20).h + MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((24).r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: (20).r,
                    offset: Offset(0, (-4).h),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Drag Handle
                  Center(
                    child: Container(
                      width: (40).w,
                      height: (4).h,
                      margin: EdgeInsets.only(bottom: (12).h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular((2).r),
                      ),
                    ),
                  ),

                  // Header Row: "Select Vehicle", "4 Units" pill, and "✕" close button
                  Row(
                    children: [
                      Text(
                        'Select Vehicle',
                        style: GoogleFonts.poppins(
                          fontSize: (16.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                      SizedBox(width: (8).w),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (8).w,
                          vertical: (2.5).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular((10).r),
                        ),
                        child: Text(
                          '${vehicles.length} Units',
                          style: GoogleFonts.poppins(
                            fontSize: (10).sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: (32).w,
                          height: (32).w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: (18).sp,
                            color: subText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (3).h),
                  Text(
                    'Choose a vehicle to manage operational dates & availability slots',
                    style: GoogleFonts.poppins(
                      fontSize: (11).sp,
                      color: subText,
                    ),
                  ),
                  SizedBox(height: (14).h),

                  // Search Bar
                  Container(
                    height: (42).h,
                    padding: EdgeInsets.symmetric(horizontal: (12).w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular((12).r),
                      border: Border.all(color: cardBorder, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: (18).sp,
                          color: const Color(0xFF94A3B8),
                        ),
                        SizedBox(width: (8).w),
                        Expanded(
                          child: TextField(
                            controller: searchController,
                            onChanged: (val) {
                              setModalState(() {
                                searchQuery = val;
                              });
                            },
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              color: darkText,
                            ),
                            decoration: AppTheme.borderlessDecoration(
                              hintText: 'Search by registration or model...',
                              hintStyle: GoogleFonts.poppins(
                                fontSize: (11.5).sp,
                                color: const Color(0xFF94A3B8),
                              ),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        if (searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              searchController.clear();
                              setModalState(() {
                                searchQuery = '';
                              });
                            },
                            child: Icon(
                              Icons.cancel_rounded,
                              size: (16).sp,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: (12).h),

                  // Category Filter Chips
                  SizedBox(
                    height: (32).h,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterPill(
                          label: 'All 4',
                          isSelected: selectedCategory == 'All',
                          onTap: () => setModalState(() => selectedCategory = 'All'),
                        ),
                        SizedBox(width: (8).w),
                        _buildFilterPill(
                          label: 'Tempo Traveller 2',
                          isSelected: selectedCategory == 'Tempo Traveller',
                          onTap: () => setModalState(() => selectedCategory = 'Tempo Traveller'),
                        ),
                        SizedBox(width: (8).w),
                        _buildFilterPill(
                          label: 'Mini Bus 1',
                          isSelected: selectedCategory == 'Mini Bus',
                          onTap: () => setModalState(() => selectedCategory = 'Mini Bus'),
                        ),
                        SizedBox(width: (8).w),
                        _buildFilterPill(
                          label: 'Luxury Coach 1',
                          isSelected: selectedCategory == 'Luxury Coach',
                          onTap: () => setModalState(() => selectedCategory = 'Luxury Coach'),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: (14).h),

                  // Vehicle Cards List
                  Expanded(
                    child: filteredVehicles.isEmpty
                        ? Center(
                            child: Text(
                              'No vehicles match your search.',
                              style: GoogleFonts.poppins(
                                fontSize: (12).sp,
                                color: subText,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: filteredVehicles.length,
                            separatorBuilder: (context, index) => SizedBox(height: (10).h),
                            itemBuilder: (context, index) {
                              final v = filteredVehicles[index];
                              final originalIndex = vehicles.indexOf(v);
                              final isSelected = originalIndex == tempSelectedIndex;

                              return GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    tempSelectedIndex = originalIndex;
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.all((10).w),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFF0FDF4)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular((14).r),
                                    border: Border.all(
                                      color: isSelected
                                          ? const Color(0xFF86EFAC)
                                          : cardBorder,
                                      width: isSelected ? 1.4 : 1.0,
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
                                    children: [
                                      // Thumbnail with Seat Badge Overlay
                                      Container(
                                        width: (64).w,
                                        height: (52).h,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular((10).r),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular((10).r),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Padding(
                                                padding: EdgeInsets.only(bottom: (12).h),
                                                child: Image.asset(
                                                  v['image'] as String,
                                                  fit: BoxFit.contain,
                                                  errorBuilder: (context, error, stackTrace) => Icon(
                                                    Icons.directions_bus_rounded,
                                                    color: subText,
                                                    size: (24).sp,
                                                  ),
                                                ),
                                              ),
                                              Positioned(
                                                bottom: 0,
                                                left: 0,
                                                right: 0,
                                                child: Container(
                                                  height: (14).h,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF0F172A).withValues(alpha: 0.75),
                                                  ),
                                                  child: Text(
                                                    v['seats'] as String,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: (8).sp,
                                                      fontWeight: FontWeight.w700,
                                                      color: Colors.white,
                                                      letterSpacing: 0.3,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: (10).w),

                                      // Middle Specs & Status Badge
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    v['regNumber'] as String,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: (12.5).sp,
                                                      fontWeight: FontWeight.w700,
                                                      color: darkText,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (v['isVerified'] == true) ...[
                                                  SizedBox(width: (4).w),
                                                  Icon(
                                                    Icons.verified_rounded,
                                                    size: (14).sp,
                                                    color: const Color(0xFF0284C7),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            SizedBox(height: (2).h),
                                            Text(
                                              v['specs'] as String,
                                              style: GoogleFonts.poppins(
                                                fontSize: (10).sp,
                                                color: subText,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            SizedBox(height: (4).h),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: (7).w,
                                                vertical: (2).h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: v['badgeBg'] as Color,
                                                borderRadius: BorderRadius.circular((8).r),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Container(
                                                    width: (4.5).w,
                                                    height: (4.5).w,
                                                    decoration: BoxDecoration(
                                                      color: v['badgeDot'] as Color,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  SizedBox(width: (4).w),
                                                  Flexible(
                                                    child: Text(
                                                      v['statusBadge'] as String,
                                                      style: GoogleFonts.poppins(
                                                        fontSize: (9).sp,
                                                        fontWeight: FontWeight.w600,
                                                        color: v['badgeText'] as Color,
                                                      ),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: (8).w),

                                      // Selection Radio / Check Indicator
                                      Icon(
                                        isSelected
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        size: (22).sp,
                                        color: isSelected
                                            ? const Color(0xFF00CED1)
                                            : const Color(0xFFBAE6FD),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  SizedBox(height: (12).h),

                  // Confirm Selection Button
                  Container(
                    width: double.infinity,
                    height: (48).h,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00CED1), Color(0xFF007A8A)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular((14).r),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF007A8A).withValues(alpha: 0.25),
                          blurRadius: (8).r,
                          offset: Offset(0, (3).h),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular((14).r),
                        ),
                      ),
                      onPressed: () {
                        final currentMonth = slotProvider.currentMonth;
                        final selectedDay = slotProvider.selectedDay;
                        final nextFrom = DateTime(
                          currentMonth.year,
                          currentMonth.month,
                          selectedDay,
                        );
                        slotProvider.setSelectedVehicleIndex(tempSelectedIndex);
                        slotProvider.setFromDate(nextFrom);
                        slotProvider.setToDate(
                          nextFrom.add(const Duration(days: 3)),
                        );
                        slotProvider.setSelectedTab(1);
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Managing slots for ${vehicles[tempSelectedIndex]['regNumber']}...',
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                            ),
                            backgroundColor: cyanBrand,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: Colors.white,
                            size: (18).sp,
                          ),
                          SizedBox(width: (6).w),
                          Text(
                            'Confirm Selection',
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (6).h),
        decoration: BoxDecoration(
          color: isSelected ? cyanBrand : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular((16).r),
          border: isSelected
              ? null
              : Border.all(color: cardBorder, width: 0.8),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: (11).sp,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : darkText,
          ),
        ),
      ),
    );
  }

  Future<void> _pickFromDate() async {
    final slotProvider = context.read<OwnerSlotProvider>();
    final picked = await showDatePicker(
      context: context,
      initialDate: slotProvider.fromDate,
      firstDate: OwnerSlotProvider.minDate,
      lastDate: OwnerSlotProvider.maxDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      slotProvider.setFromDate(picked);
    }
  }

  Future<void> _pickToDate() async {
    final slotProvider = context.read<OwnerSlotProvider>();
    final fromDate = slotProvider.fromDate;
    final toDate = slotProvider.toDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: toDate.isBefore(fromDate) ? fromDate : toDate,
      firstDate: fromDate,
      lastDate: OwnerSlotProvider.maxDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      slotProvider.setToDate(picked);
    }
  }

  Future<void> _pickStartTime() async {
    final slotProvider = context.read<OwnerSlotProvider>();
    final picked = await showTimePicker(
      context: context,
      initialTime: slotProvider.startTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      slotProvider.setStartTime(picked);
    }
  }

  Future<void> _pickEndTime() async {
    final slotProvider = context.read<OwnerSlotProvider>();
    final picked = await showTimePicker(
      context: context,
      initialTime: slotProvider.endTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: cyanBrand,
              onPrimary: Colors.white,
              onSurface: darkText,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      slotProvider.setEndTime(picked);
    }
  }

  void _showTripTypePicker() {
    final slotProvider = context.read<OwnerSlotProvider>();
    final types = [
      'All Trip Types (Outstation & Local)',
      'Outstation Only',
      'Local Only',
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((20).r)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (16).h),
                child: Text(
                  'Select Trip Type',
                  style: GoogleFonts.poppins(
                    fontSize: (15).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ),
              ...types.map((type) {
                final isSelected = type == slotProvider.selectedTripType;
                return ListTile(
                  title: Text(
                    type,
                    style: GoogleFonts.poppins(
                      fontSize: (13).sp,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? const Color(0xFF007A8A) : darkText,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: const Color(0xFF007A8A),
                          size: (20).sp,
                        )
                      : null,
                  onTap: () {
                    slotProvider.setSelectedTripType(type);
                    Navigator.of(context).pop();
                  },
                );
              }),
              SizedBox(height: (12).h),
            ],
          ),
        );
      },
    );
  }

  // ===========================================================================
  // 1. SEGMENTED TAB SELECTOR (Component 135: Single Capsule Pill Design)
  // ===========================================================================
  Widget _buildTabSelector() {
    final selectedTab = context.select<OwnerSlotProvider, int>(
      (provider) => provider.selectedTab,
    );
    return Container(
      height: (46).h,
      padding: EdgeInsets.all((3.5).w),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF8FF),
        borderRadius: BorderRadius.circular((24).r),
      ),
      child: Row(
        children: [
          // Tab 0: Date Slots
          Expanded(
            child: GestureDetector(
              onTap: () => context.read<OwnerSlotProvider>().setSelectedTab(0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: selectedTab == 0
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF00CED1),
                            Color(0xFF007A8A),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : null,
                  borderRadius: BorderRadius.circular((22).r),
                ),
                alignment: Alignment.center,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: (6).w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_month_outlined,
                        size: (16).sp,
                        color: selectedTab == 0
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                      SizedBox(width: (6).w),
                      Flexible(
                        child: Text(
                          'Date Slots',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: selectedTab == 0
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: selectedTab == 0
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Tab 1: Time Slots
          Expanded(
            child: GestureDetector(
              onTap: () => context.read<OwnerSlotProvider>().setSelectedTab(1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: selectedTab == 1
                      ? const LinearGradient(
                          colors: [
                            Color(0xFF00CED1),
                            Color(0xFF007A8A),
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : null,
                  borderRadius: BorderRadius.circular((22).r),
                ),
                alignment: Alignment.center,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: (6).w),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: (16).sp,
                        color: selectedTab == 1
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                      SizedBox(width: (6).w),
                      Flexible(
                        child: Text(
                          'Time Slots',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: selectedTab == 1
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: selectedTab == 1
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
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
  // 2. CALENDAR CARD (Jan 2025 to Dec 2040, Grid, Status Dots & Legend)
  // ===========================================================================
  void _onPreviousMonth() {
    context.read<OwnerSlotProvider>().previousMonth();
  }

  void _onNextMonth() {
    context.read<OwnerSlotProvider>().nextMonth();
  }

  void _showMonthYearPicker() {
    final slotProvider = context.read<OwnerSlotProvider>();
    final currentMonth = slotProvider.currentMonth;
    int tempYear = currentMonth.year;
    int tempMonth = currentMonth.month;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                (18).w,
                (16).h,
                (18).w,
                (24).h + MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((24).r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: (20).r,
                    offset: Offset(0, (-4).h),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: (40).w,
                      height: (4).h,
                      margin: EdgeInsets.only(bottom: (14).h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular((2).r),
                      ),
                    ),
                  ),

                  // Header row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Month & Year',
                            style: GoogleFonts.poppins(
                              fontSize: (16).sp,
                              fontWeight: FontWeight.w700,
                              color: darkText,
                            ),
                          ),
                          SizedBox(height: (2).h),
                          Text(
                            'Available Jan 2025 – Dec 2040',
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w400,
                              color: subText,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: subText, size: (22).sp),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  SizedBox(height: (16).h),

                  // Year Section
                  Text(
                    'Year',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (8).h),
                  SizedBox(
                    height: (38).h,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 16, // 2025 to 2040
                      separatorBuilder: (context, index) => SizedBox(width: (8).w),
                      itemBuilder: (context, index) {
                        final year = 2025 + index;
                        final isSelected = year == tempYear;
                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              tempYear = year;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: EdgeInsets.symmetric(
                              horizontal: (14).w,
                              vertical: (8).h,
                            ),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? const LinearGradient(
                                      colors: [Color(0xFF00CED1), Color(0xFF007A8A)],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    )
                                  : null,
                              color: isSelected ? null : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular((18).r),
                              border: Border.all(
                                color: isSelected ? Colors.transparent : cardBorder,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$year',
                              style: GoogleFonts.poppins(
                                fontSize: (12).sp,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? Colors.white : darkText,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: (18).h),

                  // Month Section
                  Text(
                    'Month',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: darkText,
                    ),
                  ),
                  SizedBox(height: (8).h),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 2.1,
                    ),
                    itemBuilder: (context, index) {
                      final monthIndex = index + 1;
                      final isSelected = monthIndex == tempMonth;
                      return GestureDetector(
                        onTap: () {
                          setModalState(() {
                            tempMonth = monthIndex;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [Color(0xFF00CED1), Color(0xFF007A8A)],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  )
                                : null,
                            color: isSelected ? null : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular((10).r),
                            border: Border.all(
                              color: isSelected ? Colors.transparent : cardBorder,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            OwnerSlotProvider.shortMonthNames[index],
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected ? Colors.white : darkText,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: (20).h),

                  // Apply CTA Button
                  SizedBox(
                    width: double.infinity,
                    height: (46).h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cyanBrand,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular((14).r),
                        ),
                      ),
                      onPressed: () {
                        slotProvider.setMonthYear(tempYear, tempMonth);
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        'Apply',
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCalendarCard() {
    final currentMonth = context.select<OwnerSlotProvider, DateTime>(
      (provider) => provider.currentMonth,
    );
    final bool canGoBack = currentMonth.isAfter(OwnerSlotProvider.minDate);
    final bool canGoForward = currentMonth.isBefore(OwnerSlotProvider.maxDate);

    return Container(
      padding: EdgeInsets.all((16).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        children: [
          // Month navigation header: < [Month] [Year] ▾ >
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: canGoBack ? darkText : const Color(0xFFCBD5E1),
                  size: (22).sp,
                ),
                onPressed: canGoBack ? _onPreviousMonth : null,
              ),
              Flexible(
                child: InkWell(
                  onTap: _showMonthYearPicker,
                  borderRadius: BorderRadius.circular((8).r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: (6).w,
                      vertical: (4).h,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${OwnerSlotProvider.monthNames[currentMonth.month - 1]} ${currentMonth.year}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (14).sp,
                              fontWeight: FontWeight.w700,
                              color: darkText,
                            ),
                          ),
                        ),
                        SizedBox(width: (2).w),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: (20).sp,
                          color: const Color(0xFF0284C7),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  color: canGoForward ? darkText : const Color(0xFFCBD5E1),
                  size: (22).sp,
                ),
                onPressed: canGoForward ? _onNextMonth : null,
              ),
            ],
          ),
          SizedBox(height: (12).h),

          // Days of the week row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              _WeekdayHeader('Mon'),
              _WeekdayHeader('Tue'),
              _WeekdayHeader('Wed'),
              _WeekdayHeader('Thu'),
              _WeekdayHeader('Fri'),
              _WeekdayHeader('Sat'),
              _WeekdayHeader('Sun', isHighlight: true),
            ],
          ),
          SizedBox(height: (12).h),

          // Dynamic Calendar Grid (calculates for selected month)
          _buildCalendarRows(),
          SizedBox(height: (16).h),

          // Calendar Status Legend
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: (8).w, vertical: (10).h),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceAround,
              spacing: (8).w,
              runSpacing: (6).h,
              children: [
                _buildLegendItem(const Color(0xFF22C55E), 'Available'),
                _buildLegendItem(const Color(0xFFEAB308), 'Booked'),
                _buildLegendItem(const Color(0xFFEF4444), 'Blocked'),
                _buildLegendItem(const Color(0xFF94A3B8), 'Synced', isRing: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Dynamic Calendar Day Grid matching Figma design for any month in 2025-2040
  Widget _buildCalendarRows() {
    final slotProvider = context.watch<OwnerSlotProvider>();
    final currentMonth = slotProvider.currentMonth;
    final selectedDay = slotProvider.selectedDay;
    final dayStatusColors = slotProvider.dayStatusColors;
    final int year = currentMonth.year;
    final int month = currentMonth.month;
    final int daysInCurrentMonth = DateTime(year, month + 1, 0).day;
    final int firstWeekday = DateTime(year, month, 1).weekday; // 1: Mon, 7: Sun

    // Leading days from previous month
    final int leadingDaysCount = firstWeekday - 1;
    final int daysInPrevMonth = DateTime(year, month, 0).day;

    final List<_CalendarDayData> allDays = [];

    // Add previous month trailing days
    for (int i = leadingDaysCount - 1; i >= 0; i--) {
      allDays.add(_CalendarDayData(
        dayNumber: daysInPrevMonth - i,
        isOtherMonth: true,
      ));
    }

    // Add current month days
    for (int d = 1; d <= daysInCurrentMonth; d++) {
      allDays.add(_CalendarDayData(
        dayNumber: d,
        isOtherMonth: false,
      ));
    }

    // Trailing days from next month to complete full grid (35 or 42 cells)
    final int targetCells = (allDays.length <= 35) ? 35 : 42;
    final int trailingDaysNeeded = targetCells - allDays.length;
    for (int d = 1; d <= trailingDaysNeeded; d++) {
      allDays.add(_CalendarDayData(
        dayNumber: d,
        isOtherMonth: true,
      ));
    }

    // Split into weeks of 7 days
    final List<List<_CalendarDayData>> monthWeeks = [];
    for (int i = 0; i < allDays.length; i += 7) {
      monthWeeks.add(allDays.sublist(i, i + 7));
    }

    final bool isNov2026 = (year == 2026 && month == 11);

    return Column(
      children: monthWeeks.map((week) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: (3).h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: week.map((dayData) {
              final bool isSelected = !dayData.isOtherMonth &&
                  dayData.dayNumber == selectedDay;

              // In Nov 2026, use exact Figma status colors; in other months, general availability dots
              final Color? dotColor = (!dayData.isOtherMonth && isNov2026)
                  ? dayStatusColors[dayData.dayNumber]
                  : (!dayData.isOtherMonth && dayStatusColors.containsKey(dayData.dayNumber))
                      ? dayStatusColors[dayData.dayNumber]
                      : null;

              return GestureDetector(
                onTap: () {
                  if (!dayData.isOtherMonth) {
                    context
                        .read<OwnerSlotProvider>()
                        .setSelectedDay(dayData.dayNumber);
                  }
                },
                child: SizedBox(
                  width: (32).w,
                  height: (32).w,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Selected Day Circle
                      if (isSelected)
                        Container(
                          width: (30).w,
                          height: (30).w,
                          decoration: const BoxDecoration(
                            color: cyanBrand,
                            shape: BoxShape.circle,
                          ),
                        ),

                      // Day Number Text
                      Center(
                        child: Text(
                          '${dayData.dayNumber}',
                          style: GoogleFonts.poppins(
                            fontSize: (11.5).sp,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : dayData.isOtherMonth
                                    ? const Color(0xFFCBD5E1)
                                    : darkText,
                          ),
                        ),
                      ),

                      // Tiny white dot below number on selected day (as in Figma)
                      if (isSelected)
                        Positioned(
                          bottom: (2.5).h,
                          child: Container(
                            width: (3).w,
                            height: (3).w,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),

                      // Status Dot
                      if (dotColor != null && !isSelected)
                        Positioned(
                          bottom: (1.5).h,
                          child: Container(
                            width: (4.5).w,
                            height: (4.5).w,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  /// Calendar Legend Item (colored circle + label)
  Widget _buildLegendItem(Color color, String label, {bool isRing = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: (7).w,
          height: (7).w,
          decoration: BoxDecoration(
            color: isRing ? Colors.transparent : color,
            shape: BoxShape.circle,
            border: isRing ? Border.all(color: color, width: 1.2) : null,
          ),
        ),
        SizedBox(width: (4).w),
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: (10).sp,
            fontWeight: FontWeight.w500,
            color: subText,
          ),
        ),
      ],
    );
  }

  // ===========================================================================
  // 3. VEHICLE SLOT CARD (Thumbnail, Registration, Specs & Status Pill)
  // ===========================================================================
  Widget _buildVehicleSlotCard({
    required String regNumber,
    required String vehicleSpecs,
    required String statusText,
    required Color statusColor,
    required Color statusBgColor,
    Color? dotColor,
    required String imageAsset,
    String? slotDetails,
  }) {
    final Color bulletColor = dotColor ?? statusColor;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (12).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((14).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        children: [
          // Vehicle Thumbnail (increased height and width)
          Container(
            width: (76).w,
            height: (58).h,
            padding: EdgeInsets.all((3).w),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((8).r),
              child: Image.asset(
                imageAsset,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.directions_bus_rounded,
                  color: subText,
                  size: (26).sp,
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),

          // Vehicle Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  regNumber,
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                SizedBox(height: (3).h),
                Text(
                  vehicleSpecs,
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w400,
                    color: subText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (slotDetails != null && slotDetails.isNotEmpty) ...[
                  SizedBox(height: (4).h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: (6).w, vertical: (2).h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular((6).r),
                      border: Border.all(color: const Color(0xFFBBF7D0), width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: (10).sp,
                          color: const Color(0xFF16A34A),
                        ),
                        SizedBox(width: (4).w),
                        Flexible(
                          child: Text(
                            slotDetails,
                            style: GoogleFonts.poppins(
                              fontSize: (9).sp,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF15803D),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Status Badge Pill
          Container(
            padding: EdgeInsets.symmetric(horizontal: (8).w, vertical: (4).h),
            decoration: BoxDecoration(
              color: statusBgColor,
              borderRadius: BorderRadius.circular((12).r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: (5).w,
                  height: (5).w,
                  decoration: BoxDecoration(
                    color: bulletColor,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: (4).w),
                Text(
                  statusText,
                  style: GoogleFonts.poppins(
                    fontSize: (9.5).sp,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper class for Weekday Headers
class _WeekdayHeader extends StatelessWidget {
  final String text;
  final bool isHighlight;

  const _WeekdayHeader(this.text, {this.isHighlight = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (32).w,
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: (10.5).sp,
            fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
            color: isHighlight ? const Color(0xFF00BDD6) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}

/// Data class for calendar grid cells
class _CalendarDayData {
  final int dayNumber;
  final bool isOtherMonth;

  const _CalendarDayData({
    required this.dayNumber,
    this.isOtherMonth = false,
  });
}
