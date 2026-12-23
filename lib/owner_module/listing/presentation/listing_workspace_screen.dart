import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class ListingWorkspaceScreen extends StatefulWidget {
  const ListingWorkspaceScreen({super.key});

  @override
  State<ListingWorkspaceScreen> createState() => _ListingWorkspaceScreenState();
}

class _ListingWorkspaceScreenState extends State<ListingWorkspaceScreen> {
  static const Color cyanBrand = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFB3EF04);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color mutedTextColor = Color(0xFF757575);
  static const Color cardBg = Color(0xFFF8F9FA);

  void _openAddVehicleWizard({VehicleModel? initialVehicle}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
      ),
      builder: (ctx) => _AddVehicleWizardSheet(initialVehicle: initialVehicle),
    );
  }

  void _showRespondToEnquiryDialog(EnquiryModel enquiry) {
    final responseCtrl = TextEditingController(
      text:
          'Hello ${enquiry.travellerName}, vehicle is available on ${enquiry.tripDate}. Indicative quote is ₹22/km + driver beta. Kindly confirm.',
    );

    bool hasResponseError = false;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final radius = BorderRadius.circular((12).r);
            return AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular((20).r),
              ),
              title: Text(
                'Respond to Traveller',
                style: GoogleFonts.poppins(
                  fontSize: (16).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Traveller: ${enquiry.travellerName} (${enquiry.passengerCount} Passengers)',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      color: mutedTextColor,
                    ),
                  ),
                  Text(
                    'Route: ${enquiry.pickupLocation} ➔ ${enquiry.destination}',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                  SizedBox(height: (12).h),
                  TextField(
                    key: const ValueKey('workspace_enquiry_response_input'),
                    controller: responseCtrl,
                    maxLines: 3,
                    style: GoogleFonts.poppins(fontSize: (12.5).sp),
                    decoration: InputDecoration(
                      labelText: 'Your Quote / Availability Note',
                      labelStyle: GoogleFonts.poppins(fontSize: (12).sp),
                      border: FormValidationHelper.inputBorder(
                        borderRadius: radius,
                        hasError: hasResponseError,
                        normalColor: const Color(0xFF94A3B8),
                      ),
                      enabledBorder: FormValidationHelper.inputBorder(
                        borderRadius: radius,
                        hasError: hasResponseError,
                        normalColor: const Color(0xFF94A3B8),
                      ),
                      focusedBorder: FormValidationHelper.inputBorder(
                        borderRadius: radius,
                        hasError: hasResponseError,
                        normalColor: cyanBrand,
                        normalWidth: 1.4,
                      ),
                    ),
                  ),
                  if (hasResponseError) ...[
                    SizedBox(height: (6).h),
                    Text(
                      'Please enter your quote or availability note.',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: FormValidationHelper.errorBorderColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.poppins(
                      color: mutedTextColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cyanBrand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular((10).r),
                    ),
                  ),
                  onPressed: () async {
                    final empty = responseCtrl.text.trim().isEmpty;
                    setDialogState(() {
                      hasResponseError = empty;
                    });
                    if (empty) return;
                    await context
                        .read<OwnerVehicleListingProvider>()
                        .respondToEnquiry(enquiryId: enquiry.id);
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Response sent to traveller successfully!'),
                        backgroundColor: Color(0xFF2E7D32),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: Text(
                    'Send Response',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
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
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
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
                  Builder(
                    builder: (context) {
                      String activePlan = 'Growing Fleet';
                      try {
                        activePlan = context
                            .watch<OwnerSubscriptionProvider>()
                            .currentPlan;
                      } on ProviderNotFoundException {
                        activePlan = 'Growing Fleet';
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
                ],
              ),

              SizedBox(height: (16).h),

              // Metric Summary Row (4 stats cards)
              _buildMetricSummaryRow(),

              SizedBox(height: (18).h),

              // Floating Gradient Button: "+ Add New Vehicle"
              GestureDetector(
                onTap: _openAddVehicleWizard,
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

              // Section B: My Vehicles
              Text(
                'My Registered Fleet',
                style: GoogleFonts.poppins(
                  fontSize: (16).sp,
                  fontWeight: FontWeight.w700,
                  color: darkTextColor,
                ),
              ),
              SizedBox(height: (10).h),
              _buildOwnerVehiclesList(),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildMetricSummaryRow() {
    final provider = context.read<OwnerVehicleListingProvider>();
    return StreamBuilder<List<VehicleModel>>(
      stream: provider.getOwnerVehiclesStream(),
      builder: (context, vehicleSnap) {
        final vehicles = vehicleSnap.data ?? const <VehicleModel>[];
        final totalCount = vehicles.length;
        final approvedCount =
            vehicles.where((v) => v.status == 'approved').length;
        final underReviewCount = vehicles
            .where(
              (v) =>
                  v.status == 'under_review' ||
                  v.status == 'pending' ||
                  v.verificationBadge == 'Verification Pending' ||
                  v.verificationBadge == 'Under Review',
            )
            .length;
        return StreamBuilder<List<EnquiryModel>>(
          stream: provider.getOwnerIncomingEnquiriesStream(),
          builder: (context, enqSnap) {
            final enquiriesCount = enqSnap.data?.length ?? 0;
            return Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Listed',
                    '$totalCount',
                    cyanBrand,
                    Icons.directions_bus_rounded,
                  ),
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: _buildStatCard(
                    'Approved',
                    '$approvedCount',
                    const Color(0xFF2E7D32),
                    Icons.check_circle_rounded,
                  ),
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: _buildStatCard(
                    'Under Review',
                    '$underReviewCount',
                    const Color(0xFFEF6C00),
                    Icons.hourglass_top_rounded,
                  ),
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: _buildStatCard(
                    'New Enquiries',
                    '$enquiriesCount',
                    const Color(0xFF0288D1),
                    Icons.mark_email_unread_rounded,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(String title, String count, Color color, IconData icon) {
    return Container(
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
    return StreamBuilder<List<EnquiryModel>>(
      stream: context
          .read<OwnerVehicleListingProvider>()
          .getOwnerIncomingEnquiriesStream(),
      builder: (context, snapshot) {
        final enquiries = snapshot.data ?? [];
        if (enquiries.isEmpty) {
          return Container(
            padding: EdgeInsets.all((16).w),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular((14).r),
            ),
            child: Center(
              child: Text(
                'No new enquiries from travellers yet.',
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
        final double scaledBase = (165).h;
        final double minCardHeight = scaledBase < 165.0 ? 165.0 : scaledBase;
        final double cardHeight =
            minCardHeight + (textScale > 1.0 ? (textScale - 1.0) * 200.0 : 0.0);
        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: enquiries.length,
            separatorBuilder: (context, index) => SizedBox(width: (12).w),
            itemBuilder: (context, index) {
              final enq = enquiries[index];
              return Container(
                width: (260).w,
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
                                enq.travellerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (13).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                            ),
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
                                '${enq.passengerCount} Pass.',
                                style: GoogleFonts.poppins(
                                  fontSize: (10).sp,
                                  color: const Color(0xFF0288D1),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: (4).h),
                        Text(
                          'Route: ${enq.pickupLocation} ➔ ${enq.destination}',
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            color: mutedTextColor,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Date: ${enq.tripDate} (${enq.tripType})',
                          style: GoogleFonts.poppins(
                            fontSize: (11).sp,
                            fontWeight: FontWeight.w500,
                            color: cyanBrand,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            enq.status == 'responded'
                                ? 'Responded'
                                : 'Pending Action',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              color: enq.status == 'responded'
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFFEF6C00),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(width: (6).w),
                        GestureDetector(
                          onTap: () => _showRespondToEnquiryDialog(enq),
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
        );
      },
    );
  }

  Widget _buildOwnerVehiclesList() {
    return StreamBuilder<List<VehicleModel>>(
      stream: context
          .read<OwnerVehicleListingProvider>()
          .getOwnerVehiclesStream(),
      builder: (context, snapshot) {
        final vehicles = snapshot.data ?? [];
        if (vehicles.isEmpty) {
          return Center(
            child: Text(
              'No vehicles listed yet. Tap "+ Add New Vehicle" above.',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedTextColor,
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: vehicles.length,
          separatorBuilder: (context, index) => SizedBox(height: (12).h),
          itemBuilder: (context, index) {
            final v = vehicles[index];
            final isApproved = v.status == 'approved';
            final isRejected = v.status == 'rejected';
            final Color badgeBgColor = isApproved
                ? const Color(0xFFE8F5E9)
                : (isRejected
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFFFF3E0));
            final Color badgeTextColor = isApproved
                ? const Color(0xFF2E7D32)
                : (isRejected
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFEF6C00));
            final String badgeLabel = isApproved
                ? v.verificationBadge
                : (isRejected
                    ? 'Rejected'
                    : (v.verificationBadge == 'Under Review' ||
                            v.verificationBadge.trim().isEmpty
                        ? 'Verification Pending'
                        : v.verificationBadge));

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final previewData = OwnerListingPreviewData(
                  vehicleType: v.category,
                  vehicleName: v.name,
                  seatingCapacityText: '${v.capacity}',
                  seatingCapacity: v.capacity,
                  exteriorPhoto: OwnerListingPhoto(
                    label: 'Exterior',
                    pathOrUrl: v.imageUrl,
                  ),
                  selectedAmenities: v.amenities,
                  serviceAreas: v.serviceDistricts,
                  selectedTripTypes: v.tripTypes,
                  priceText: v.indicativeRate,
                  verificationStatus: v.verificationBadge,
                );
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OwnerListingPreviewScreen(
                      data: previewData,
                    ),
                  ),
                );
              },
              child: Container(
                padding: EdgeInsets.all((12).w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((16).r),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular((10).r),
                      child: Container(
                        width: (64).w,
                        height: (64).w,
                        color: cardBg,
                        child: Image.asset(
                          v.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.directions_bus_rounded,
                            color: cyanBrand,
                            size: (28).sp,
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
                            v.name,
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),
                          SizedBox(height: (4).h),
                          Text(
                            '${v.capacity} Seater • ${v.serviceDistricts.take(2).join(', ')}',
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              color: mutedTextColor,
                            ),
                          ),
                          SizedBox(height: (4).h),
                          Wrap(
                            spacing: (6).w,
                            runSpacing: (4).h,
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: (6).w,
                                  vertical: (2).h,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBgColor,
                                  borderRadius: BorderRadius.circular((6).r),
                                ),
                                child: Text(
                                  badgeLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: (10).sp,
                                    fontWeight: FontWeight.w600,
                                    color: badgeTextColor,
                                  ),
                                ),
                              ),
                              if (v.status == 'paused')
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: (6).w,
                                    vertical: (2).h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular((6).r),
                                  ),
                                  child: Text(
                                    'Paused',
                                    style: GoogleFonts.poppins(
                                      fontSize: (10).sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Edit Vehicle shortcut
                    IconButton(
                      key: ValueKey('workspace_edit_button_${v.id}'),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: (32).w,
                        minHeight: (32).w,
                      ),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: cyanBrand,
                      ),
                      onPressed: () =>
                          _openAddVehicleWizard(initialVehicle: v),
                    ),
                    // Manage Slots shortcut
                    IconButton(
                      key: ValueKey('workspace_slots_button_${v.id}'),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: (32).w,
                        minHeight: (32).w,
                      ),
                      icon: const Icon(
                        Icons.calendar_month_outlined,
                        color: cyanBrand,
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const OwnerManageSlotsScreen(),
                          ),
                        );
                      },
                    ),
                    // Pause / Unpause toggle
                    IconButton(
                      key: ValueKey('workspace_toggle_status_${v.id}'),
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(
                        minWidth: (32).w,
                        minHeight: (32).w,
                      ),
                      icon: Icon(
                        v.status == 'paused'
                            ? Icons.play_circle_filled_rounded
                            : Icons.pause_circle_filled_rounded,
                        color: v.status == 'paused' ? Colors.orange : cyanBrand,
                      ),
                      onPressed: () {
                        context
                            .read<OwnerVehicleListingProvider>()
                            .toggleVehicleStatus(v.id, v.status);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Stepped Modal Wizard for Adding or Editing a Vehicle
class _AddVehicleWizardSheet extends StatefulWidget {
  final VehicleModel? initialVehicle;

  const _AddVehicleWizardSheet({this.initialVehicle});

  @override
  State<_AddVehicleWizardSheet> createState() => _AddVehicleWizardSheetState();
}

class _AddVehicleWizardSheetState extends State<_AddVehicleWizardSheet> {
  static const Color cyanBrand = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFB3EF04);
  static const Color darkTextColor = Color(0xFF1E2022);

  static const List<String> _validCategories = [
    'Tempo Traveller',
    'Tour Bus',
    'Car',
    'Van',
    'Mini Bus',
  ];

  int _currentStep = 1;

  // Step 1 Controllers
  late String _category;
  late final TextEditingController _makeModelCtrl;
  late final TextEditingController _capacityCtrl;

  // Step 2 Controllers
  late final List<String> _districts;
  late bool _isLocal;
  late bool _isOutstation;
  late bool _hasAc;
  late bool _hasReclining;
  late bool _hasAudio;

  // Step 3 Controllers
  late final TextEditingController _rateCtrl;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialVehicle;
    _category = (initial != null && _validCategories.contains(initial.category))
        ? initial.category
        : 'Tempo Traveller';
    _makeModelCtrl = TextEditingController(
      text: initial?.name ?? 'Force Urbania 2024',
    );
    _capacityCtrl = TextEditingController(
      text: initial != null ? '${initial.capacity}' : '12',
    );
    _districts = initial != null && initial.serviceDistricts.isNotEmpty
        ? List<String>.from(initial.serviceDistricts)
        : ['Coimbatore', 'Ooty', 'Tiruppur'];
    _isLocal = initial == null ||
        initial.tripTypes.any((t) => t.toLowerCase().contains('local'));
    _isOutstation = initial == null ||
        initial.tripTypes.any((t) => t.toLowerCase().contains('outstation'));
    _hasAc = initial == null ||
        initial.amenities.any((a) => a.toLowerCase().contains('ac'));
    _hasReclining = initial == null ||
        initial.amenities.any((a) =>
            a.toLowerCase().contains('reclin') ||
            a.toLowerCase().contains('pushback'));
    _hasAudio = initial == null ||
        initial.amenities.any((a) =>
            a.toLowerCase().contains('music') ||
            a.toLowerCase().contains('audio'));
    _rateCtrl = TextEditingController(
      text: initial?.indicativeRate ?? '₹24/km',
    );
  }

  // Step 4 Document Checkboxes
  bool _rcChecked = true;
  bool _permitChecked = true;
  bool _insuranceChecked = true;
  bool _fitnessChecked = true;

  bool _isSubmitting = false;
  Set<String> _invalidFields = <String>{};
  String? _validationError;

  bool _validateCurrentWizardStep() {
    final Set<String> nextInvalid = <String>{};
    String? nextError;

    if (_currentStep == 1) {
      if (_makeModelCtrl.text.trim().isEmpty) {
        nextInvalid.add('make_model');
        nextError ??= 'Please enter vehicle make & model.';
      }
      if (!FormValidationHelper.isPositiveInt(_capacityCtrl.text)) {
        nextInvalid.add('capacity');
        nextError ??= 'Seating capacity must be a positive integer.';
      }
    } else if (_currentStep == 2) {
      if (_districts.isEmpty) {
        nextInvalid.add('districts');
        nextError ??= 'Please select at least one service area.';
      }
      if (!_isLocal && !_isOutstation) {
        nextInvalid.add('trip_types');
        nextError ??= 'Please select at least one trip type.';
      }
    } else if (_currentStep == 3) {
      if (_rateCtrl.text.trim().isEmpty) {
        nextInvalid.add('rate');
        nextError ??= 'Please enter an indicative rate.';
      }
    } else if (_currentStep == 4) {
      if (!_rcChecked || !_insuranceChecked || !_fitnessChecked) {
        nextInvalid.add('documents');
        nextError ??=
            'RC, Insurance Certificate, and Fitness Certificate must be confirmed.';
      }
    }

    setState(() {
      _invalidFields = nextInvalid;
      _validationError = nextError;
    });
    return nextInvalid.isEmpty;
  }

  @override
  void dispose() {
    _makeModelCtrl.dispose();
    _capacityCtrl.dispose();
    _rateCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitListing() async {
    setState(() => _isSubmitting = true);

    final List<String> tripTypes = [];
    if (_isLocal) tripTypes.add('Local');
    if (_isOutstation) tripTypes.add('Outstation');

    final List<String> amenities = [];
    if (_hasAc) amenities.add('AC');
    if (_hasReclining) amenities.add('Reclining');
    if (_hasAudio) amenities.add('Music');

    final provider = context.read<OwnerVehicleListingProvider>();
    final initial = widget.initialVehicle;
    if (initial != null) {
      await provider.updateWorkspaceListing(
        vehicleId: initial.id,
        name: _makeModelCtrl.text.trim(),
        category: _category,
        capacity: int.tryParse(_capacityCtrl.text.trim()) ?? 12,
        serviceDistricts: _districts,
        tripTypes: tripTypes,
        amenities: amenities,
        indicativeRate: _rateCtrl.text.trim(),
      );
    } else {
      await provider.submitWorkspaceListing(
        name: _makeModelCtrl.text.trim(),
        category: _category,
        capacity: int.tryParse(_capacityCtrl.text.trim()) ?? 12,
        serviceDistricts: _districts,
        tripTypes: tripTypes,
        amenities: amenities,
        indicativeRate: _rateCtrl.text.trim(),
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            initial != null
                ? 'Vehicle updated locally (backend sync pending).'
                : 'Vehicle saved locally for review (backend sync pending).',
          ),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: (20).w,
        right: (20).w,
        top: (16).h,
      ),
      child: SingleChildScrollView(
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

            // Stepper Indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    widget.initialVehicle != null
                        ? 'Edit Vehicle (Step $_currentStep of 4)'
                        : 'Add Vehicle (Step $_currentStep of 4)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: (16).sp,
                      fontWeight: FontWeight.w700,
                      color: darkTextColor,
                    ),
                  ),
                ),
                SizedBox(width: (8).w),
                Text(
                  _getStepTitle(_currentStep),
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: cyanBrand,
                  ),
                ),
              ],
            ),
            const Divider(),
            SizedBox(height: (8).h),

            if (_currentStep == 1) _buildStep1Basics(),
            if (_currentStep == 2) _buildStep2Service(),
            if (_currentStep == 3) _buildStep3Pricing(),
            if (_currentStep == 4) _buildStep4Documents(),

            if (_validationError != null) ...[
              SizedBox(height: (10).h),
              Text(
                _validationError!,
                style: GoogleFonts.poppins(
                  fontSize: (11).sp,
                  color: FormValidationHelper.errorBorderColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],

            SizedBox(height: (20).h),

            // Next / Back Navigation Row
            Row(
              children: [
                if (_currentStep > 1) ...[
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _currentStep--;
                      _invalidFields = <String>{};
                      _validationError = null;
                    }),
                    child: Text(
                      'Back',
                      style: GoogleFonts.poppins(color: darkTextColor),
                    ),
                  ),
                  SizedBox(width: (12).w),
                ],
                Expanded(
                  child: GestureDetector(
                    onTap: _isSubmitting
                        ? null
                        : () {
                            if (!_validateCurrentWizardStep()) return;
                            if (_currentStep < 4) {
                              setState(() {
                                _currentStep++;
                                _invalidFields = <String>{};
                                _validationError = null;
                              });
                            } else {
                              _submitListing();
                            }
                          },
                    child: Container(
                      height: (48).h,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [cyanBrand, limeBrand],
                        ),
                        borderRadius: BorderRadius.circular((12).r),
                      ),
                      child: Center(
                        child: _isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : Text(
                                _currentStep == 4
                                    ? (widget.initialVehicle != null
                                        ? 'Save Changes'
                                        : 'Submit for Review')
                                    : 'Next Step',
                                style: GoogleFonts.poppins(
                                  fontSize: (14).sp,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0D0E12),
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: (16).h),
          ],
        ),
      ),
    );
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 1:
        return 'Basics';
      case 2:
        return 'Amenities';
      case 3:
        return 'Pricing';
      case 4:
      default:
        return 'Verification';
    }
  }

  Widget _buildStep1Basics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Vehicle Category', style: GoogleFonts.poppins(fontSize: (12).sp)),
        SizedBox(height: (4).h),
        DropdownButtonFormField<String>(
          initialValue: _category,
          items: const [
            DropdownMenuItem(value: 'Tempo Traveller', child: Text('Tempo Traveller')),
            DropdownMenuItem(value: 'Tour Bus', child: Text('Tour Bus')),
            DropdownMenuItem(value: 'Car', child: Text('Car / MUV / SUV')),
            DropdownMenuItem(value: 'Van', child: Text('Van / Omni')),
            DropdownMenuItem(value: 'Mini Bus', child: Text('Mini Bus')),
          ],
          onChanged: (val) => setState(() => _category = val!),
        ),
        SizedBox(height: (10).h),
        TextField(
          key: const ValueKey('wizard_make_model_input'),
          controller: _makeModelCtrl,
          decoration: InputDecoration(
            labelText: 'Make & Model Name',
            border: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('make_model'),
              normalColor: const Color(0xFF94A3B8),
            ),
            enabledBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('make_model'),
              normalColor: const Color(0xFF94A3B8),
            ),
            focusedBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('make_model'),
              normalColor: cyanBrand,
            ),
          ),
        ),
        SizedBox(height: (10).h),
        TextField(
          key: const ValueKey('wizard_capacity_input'),
          controller: _capacityCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Seating Capacity (e.g. 12)',
            border: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('capacity'),
              normalColor: const Color(0xFF94A3B8),
            ),
            enabledBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('capacity'),
              normalColor: const Color(0xFF94A3B8),
            ),
            focusedBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('capacity'),
              normalColor: cyanBrand,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Service() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Service Districts: Coimbatore, Ooty, Tiruppur',
            style: GoogleFonts.poppins(fontSize: (12).sp, fontWeight: FontWeight.w600)),
        SizedBox(height: (8).h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular((8).r),
            border: Border.all(
              color: _invalidFields.contains('trip_types')
                  ? FormValidationHelper.errorBorderColor
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              CheckboxListTile(
                title: const Text('Local Trips'),
                value: _isLocal,
                onChanged: (v) => setState(() => _isLocal = v!),
              ),
              CheckboxListTile(
                title: const Text('Outstation Trips'),
                value: _isOutstation,
                onChanged: (v) => setState(() => _isOutstation = v!),
              ),
            ],
          ),
        ),
        const Divider(),
        SwitchListTile(
          title: const Text('Air Conditioned (AC)'),
          value: _hasAc,
          onChanged: (v) => setState(() => _hasAc = v),
        ),
        SwitchListTile(
          title: const Text('Reclining'),
          value: _hasReclining,
          onChanged: (v) => setState(() => _hasReclining = v),
        ),
      ],
    );
  }

  Widget _buildStep3Pricing() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('wizard_rate_input'),
          controller: _rateCtrl,
          decoration: InputDecoration(
            labelText: 'Indicative Rate (e.g. ₹22/km or ₹4500/day)',
            border: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('rate'),
              normalColor: const Color(0xFF94A3B8),
            ),
            enabledBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('rate'),
              normalColor: const Color(0xFF94A3B8),
            ),
            focusedBorder: FormValidationHelper.inputBorder(
              borderRadius: BorderRadius.circular((8).r),
              hasError: _invalidFields.contains('rate'),
              normalColor: cyanBrand,
            ),
          ),
        ),
        SizedBox(height: (12).h),
        Text(
          'Disclaimer: Rates displayed on True Travel are indicative only. Travellers must confirm exact quote, tolls, driver allowances, and night halts directly with you.',
          style: GoogleFonts.poppins(
            fontSize: (11.5).sp,
            color: Colors.brown,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildStep4Documents() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Document Check Declaration',
          style: GoogleFonts.poppins(
            fontSize: (13).sp,
            fontWeight: FontWeight.w700,
            color: darkTextColor,
          ),
        ),
        Text(
          'True Travel provides "Verified Documents" badge based on verified RC, Insurance & Permit checks.',
          style: GoogleFonts.poppins(fontSize: (11.5).sp, color: Colors.grey),
        ),
        SizedBox(height: (8).h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular((8).r),
            border: Border.all(
              color: _invalidFields.contains('documents')
                  ? FormValidationHelper.errorBorderColor
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              CheckboxListTile(
                title: const Text('RC (Registration Certificate) Valid'),
                value: _rcChecked,
                onChanged: (v) => setState(() => _rcChecked = v!),
              ),
              CheckboxListTile(
                title: const Text('Commercial Tourist Vehicle Permit'),
                value: _permitChecked,
                onChanged: (v) => setState(() => _permitChecked = v!),
              ),
              CheckboxListTile(
                title: const Text('Commercial Vehicle Insurance Valid'),
                value: _insuranceChecked,
                onChanged: (v) => setState(() => _insuranceChecked = v!),
              ),
              CheckboxListTile(
                title: const Text('Fitness Certificate (FC) Updated'),
                value: _fitnessChecked,
                onChanged: (v) => setState(() => _fitnessChecked = v!),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
