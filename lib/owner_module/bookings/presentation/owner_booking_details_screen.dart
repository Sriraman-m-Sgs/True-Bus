import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Screen for Booking Request Details matching Figma "Android Large - 28"
class OwnerBookingDetailsScreen extends StatefulWidget {
  final String? tripPurpose;

  const OwnerBookingDetailsScreen({super.key, this.tripPurpose});

  @override
  State<OwnerBookingDetailsScreen> createState() =>
      _OwnerBookingDetailsScreenState();
}

class _OwnerBookingDetailsScreenState extends State<OwnerBookingDetailsScreen> {
  static const Color darkText = Color(0xFF1E2022);
  static const Color subText = Color(0xFF64748B);
  static const Color cyanBrand = Color(0xFF00BDD6);
  bool _isActionInFlight = false;

  void _handleAccept() {
    _showAcceptBottomSheet(context);
  }

  void _handleDecline() {
    _showDeclineBottomSheet(context);
  }

  /// Dialog displaying the confirm_tick.gif with a confirmation message
  Future<void> _showGifSuccessDialog({
    required BuildContext context,
    required String message,
    required VoidCallback onComplete,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (16).h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((20).r),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 360.0,
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (28).h),
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'Assets/owner_module/owner_homescreen_assets/confirm_tick.gif',
                  width: (110).w,
                  height: (110).w,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: (80).w,
                    height: (80).w,
                    decoration: const BoxDecoration(
                      color: Color(0xFFDCFCE7),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: const Color(0xFF16A34A),
                      size: (56).sp,
                    ),
                  ),
                ),
                SizedBox(height: (16).h),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: (16).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ],
            ),
          ),
        ),
        );
      },
    );

    await Future.delayed(const Duration(milliseconds: 1800));
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      onComplete();
    }
  }

  /// 1st Pop-up: Decline Booking Request Sheet matching Figma
  void _showDeclineBottomSheet(BuildContext context) {
    int selectedReasonIndex = 0;
    String noteText = '';

    final List<Map<String, dynamic>> declineReasons = [
      {
        'title': 'Vehicle unavailable / booked',
        'icon': Icons.event_busy_outlined,
      },
      {
        'title': 'Fare mismatch / unprofitable route',
        'icon': Icons.payments_outlined,
      },
      {
        'title': 'Maintenance or mechanical issue',
        'icon': Icons.build_outlined,
      },
      {
        'title': 'Driver unavailable',
        'icon': Icons.airline_seat_recline_normal_outlined,
      },
      {
        'title': 'Other operational reason',
        'icon': Icons.edit_note_rounded,
      },
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.92,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((24).r),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: (8).h),
                  // Drag Handle
                  Container(
                    width: (36).w,
                    height: (4).h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular((2).r),
                    ),
                  ),
                  SizedBox(height: (12).h),

                  // Scrollable Content
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        (16).w,
                        (4).h,
                        (16).w,
                        (16).h + MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Alert Circle Icon
                          Container(
                            width: (54).w,
                            height: (54).w,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFE4E6),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.priority_high_rounded,
                                color: const Color(0xFFDC2626),
                                size: (28).sp,
                              ),
                            ),
                          ),
                          SizedBox(height: (12).h),

                          // Title
                          Text(
                            'Decline Booking Request?',
                            style: GoogleFonts.poppins(
                              fontSize: (18).sp,
                              fontWeight: FontWeight.w700,
                              color: darkText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: (8).h),

                          // Request Tag Pill
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (10).w,
                              vertical: (4).h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular((12).r),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.confirmation_number_outlined,
                                  size: (13).sp,
                                  color: const Color(0xFF0F766E),
                                ),
                                SizedBox(width: (5).w),
                                Flexible(
                                  child: Text(
                                    '#BK10245 • Coimbatore to Ooty',
                                    style: GoogleFonts.poppins(
                                      fontSize: (10.5).sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF0F766E),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: (10).h),

                          // Explanation Paragraph
                          Text(
                            'Are you sure you want to decline? Once rejected, this trip will be released to other operators and Rajesh will be notified immediately.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w400,
                              color: subText,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: (16).h),

                          // Reasons Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: 'Please select a reason ',
                                        style: GoogleFonts.poppins(
                                          fontSize: (12.5).sp,
                                          fontWeight: FontWeight.w700,
                                          color: darkText,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '*',
                                        style: GoogleFonts.poppins(
                                          fontSize: (12.5).sp,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFEF4444),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(width: (8).w),
                              Text(
                                'Required',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: subText,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: (10).h),

                          // Reasons List
                          ...List.generate(declineReasons.length, (index) {
                            final bool isSelected = selectedReasonIndex == index;
                            final reason = declineReasons[index];
                            return GestureDetector(
                              onTap: () {
                                setModalState(() {
                                  selectedReasonIndex = index;
                                });
                              },
                              child: Container(
                                margin: EdgeInsets.only(bottom: (8).h),
                                padding: EdgeInsets.symmetric(
                                  horizontal: (12).w,
                                  vertical: (10).h,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFF0FDFA)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular((12).r),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF0F766E)
                                        : const Color(0xFFE2E8F0),
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      reason['icon'] as IconData,
                                      size: (18).sp,
                                      color: const Color(0xFF0F766E),
                                    ),
                                    SizedBox(width: (10).w),
                                    Expanded(
                                      child: Text(
                                        reason['title'] as String,
                                        style: GoogleFonts.poppins(
                                          fontSize: (12).sp,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: darkText,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: (18).w,
                                      height: (18).w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? const Color(0xFF0F766E)
                                              : const Color(0xFFCBD5E1),
                                          width: isSelected ? 5.5 : 1.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          SizedBox(height: (8).h),

                          // Additional Note Header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Additional Note (Optional)',
                                  style: GoogleFonts.poppins(
                                    fontSize: (11.5).sp,
                                    fontWeight: FontWeight.w600,
                                    color: darkText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: (8).w),
                              Text(
                                '${noteText.length}/140',
                                style: GoogleFonts.poppins(
                                  fontSize: (10.5).sp,
                                  color: subText,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: (6).h),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular((10).r),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: (12).w,
                              vertical: (8).h,
                            ),
                            child: TextField(
                              maxLength: 140,
                              maxLines: 2,
                              onChanged: (val) {
                                setModalState(() {
                                  noteText = val;
                                });
                              },
                              decoration: AppTheme.borderlessDecoration(
                                hintText:
                                    'Add specific details for the passenger or dispatch team..',
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: const Color(0xFF94A3B8),
                                ),
                                counterText: '',
                                contentPadding: EdgeInsets.zero,
                              ),
                              style: GoogleFonts.poppins(
                                fontSize: (11.5).sp,
                                color: darkText,
                              ),
                            ),
                          ),
                          SizedBox(height: (10).h),

                          // Badge Standing Note
                          Row(
                            children: [
                              Icon(
                                Icons.verified_outlined,
                                size: (15).sp,
                                color: const Color(0xFF0F766E),
                              ),
                              SizedBox(width: (6).w),
                              Expanded(
                                child: Text(
                                  'Prompt, clear reasons protect your True Bus badge standing.',
                                  style: GoogleFonts.poppins(
                                    fontSize: (10.5).sp,
                                    color: const Color(0xFF334155),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: (10).h),

                          // Warning Banner
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (12).w,
                              vertical: (8).h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7FEE7),
                              borderRadius: BorderRadius.circular((10).r),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: (16).sp,
                                  color: const Color(0xFF4D7C0F),
                                ),
                                SizedBox(width: (8).w),
                                Expanded(
                                  child: Text(
                                    'Frequent trip declines within 2 hours of departure may lower your fleet priority ranking on regional routes.',
                                    style: GoogleFonts.poppins(
                                      fontSize: (10).sp,
                                      color: const Color(0xFF4D7C0F),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: (10).h),
                        ],
                      ),
                    ),
                  ),

                  // Action Buttons pinned at bottom
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      (16).w,
                      (10).h,
                      (16).w,
                      (16).h + MediaQuery.of(context).viewInsets.bottom,
                    ),
                    child: Row(
                      children: [
                        // Keep Request
                        Expanded(
                          child: SizedBox(
                            height: (44).h,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF1F5F9),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular((22).r),
                                ),
                              ),
                              onPressed: () =>
                                  Navigator.of(bottomSheetContext).pop(),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Keep Request',
                                  style: GoogleFonts.poppins(
                                    fontSize: (13).sp,
                                    fontWeight: FontWeight.w700,
                                    color: darkText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: (12).w),

                        // Confirm Decline
                        Expanded(
                          child: SizedBox(
                            height: (44).h,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular((22).r),
                                ),
                              ),
                              onPressed: () {
                                if (_isActionInFlight) return;
                                _isActionInFlight = true;
                                final reasonTitle =
                                    declineReasons[selectedReasonIndex]['title']
                                        as String?;
                                context
                                    .read<OwnerDashboardProvider>()
                                    .declineBookingRequest(reason: reasonTitle);
                                Navigator.of(bottomSheetContext).pop();
                                _showGifSuccessDialog(
                                  context: context,
                                  message: 'Booking Request Declined',
                                  onComplete: () {
                                    _isActionInFlight = false;
                                    if (mounted) {
                                      Navigator.of(context).pop(false);
                                    }
                                  },
                                );
                              },
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.cancel_outlined,
                                      color: Colors.white,
                                      size: (16).sp,
                                    ),
                                    SizedBox(width: (6).w),
                                    Text(
                                      'Confirm Decline',
                                      style: GoogleFonts.poppins(
                                        fontSize: (13).sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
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
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Compact right-aligned teal text button for Assignment Verification rows.
  Widget _buildAssignmentChangeButton({required VoidCallback onPressed}) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF0E7490),
        padding: EdgeInsets.symmetric(
          horizontal: (4).w,
          vertical: (4).h,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        'Change',
        style: GoogleFonts.poppins(
          fontSize: (12).sp,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF0E7490),
        ),
      ),
    );
  }

  /// 2nd Pop-up: Accept Booking Request Sheet matching Figma
  void _showAcceptBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.92,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular((24).r),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: (8).h),
              // Drag handle
              Container(
                width: (36).w,
                height: (4).h,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular((2).r),
                ),
              ),
              SizedBox(height: (12).h),

              // Scrollable Content
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB((16).w, (4).h, (16).w, (20).h),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Top Check Badge with Sparkle
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: (60).w,
                            height: (60).w,
                            decoration: const BoxDecoration(
                              color: Color(0xFF009CA6),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: (34).sp,
                              ),
                            ),
                          ),
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: (20).w,
                              height: (20).w,
                              decoration: BoxDecoration(
                                color: const Color(0xFFCCFF00),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.0,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.auto_awesome,
                                  color: const Color(0xFF1E2022),
                                  size: (11).sp,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: (12).h),

                      // Title
                      Text(
                        'Accept Booking Request?',
                        style: GoogleFonts.poppins(
                          fontSize: (18).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: (4).h),

                      // Subtitle
                      Text(
                        'Request #BK10245 • Coimbatore to Ooty',
                        style: GoogleFonts.poppins(
                          fontSize: (12).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0E7490),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: (14).h),

                      // Trip Summary Card
                      Container(
                        padding: EdgeInsets.all((14).w),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular((14).r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.groups_rounded,
                                        size: (18).sp,
                                        color: const Color(0xFF0E7490),
                                      ),
                                      SizedBox(width: (6).w),
                                      Expanded(
                                        child: Text(
                                          '15 Travellers (Round Trip)',
                                          style: GoogleFonts.poppins(
                                            fontSize: (12.5).sp,
                                            fontWeight: FontWeight.w700,
                                            color: darkText,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: (8).w),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.currency_rupee_rounded,
                                      size: (16).sp,
                                      color: const Color(0xFF003B46),
                                    ),
                                    Text(
                                      '12,500',
                                      style: GoogleFonts.poppins(
                                        fontSize: (18).sp,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF003B46),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            SizedBox(height: (12).h),
                            Row(
                              children: [
                                // Pill 1: Vehicle Type
                                Expanded(
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: (10).w,
                                      vertical: (8).h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.circular((10).r),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: (32).w,
                                          height: (32).w,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius:
                                                BorderRadius.circular((8).r),
                                          ),
                                          child: Icon(
                                            Icons.directions_bus_rounded,
                                            size: (17).sp,
                                            color: const Color(0xFF0284C7),
                                          ),
                                        ),
                                        SizedBox(width: (8).w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Vehicle Type',
                                                style: GoogleFonts.poppins(
                                                  fontSize: (9.5).sp,
                                                  color: subText,
                                                ),
                                              ),
                                              Text(
                                                'Tempo 17S',
                                                style: GoogleFonts.poppins(
                                                  fontSize: (11.5).sp,
                                                  fontWeight: FontWeight.w700,
                                                  color: darkText,
                                                ),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(width: (10).w),

                                // Pill 2: Departs
                                Expanded(
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: (10).w,
                                      vertical: (8).h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius:
                                          BorderRadius.circular((10).r),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: (32).w,
                                          height: (32).w,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius:
                                                BorderRadius.circular((8).r),
                                          ),
                                          child: Icon(
                                            Icons.calendar_today_rounded,
                                            size: (16).sp,
                                            color: const Color(0xFF0284C7),
                                          ),
                                        ),
                                        SizedBox(width: (8).w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Departs',
                                                style: GoogleFonts.poppins(
                                                  fontSize: (9.5).sp,
                                                  color: subText,
                                                ),
                                              ),
                                              Text(
                                                '22 Nov, 07:00 AM',
                                                style: GoogleFonts.poppins(
                                                  fontSize: (11.5).sp,
                                                  fontWeight: FontWeight.w700,
                                                  color: darkText,
                                                ),
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: (16).h),

                      // Section Title: ASSIGNMENT VERIFICATION
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'ASSIGNMENT VERIFICATION',
                          style: GoogleFonts.poppins(
                            fontSize: (10.5).sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF475569),
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      SizedBox(height: (10).h),

                      // Card 1: Tempo Traveller
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (12).w,
                          vertical: (10).h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular((12).r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: (36).w,
                              height: (36).w,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDBEAFE),
                                borderRadius: BorderRadius.circular((8).r),
                              ),
                              child: Icon(
                                Icons.directions_bus_rounded,
                                color: const Color(0xFF2563EB),
                                size: (20).sp,
                              ),
                            ),
                            SizedBox(width: (10).w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          'Tempo Traveller',
                                          style: GoogleFonts.poppins(
                                            fontSize: (13).sp,
                                            fontWeight: FontWeight.w700,
                                            color: darkText,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      SizedBox(width: (6).w),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: (6).w,
                                          vertical: (2).h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFCCFF00),
                                          borderRadius:
                                              BorderRadius.circular((6).r),
                                        ),
                                        child: Text(
                                          '17 Seats',
                                          style: GoogleFonts.poppins(
                                            fontSize: (9.5).sp,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'TN 38 AB 4567',
                                    style: GoogleFonts.poppins(
                                      fontSize: (10.5).sp,
                                      color: subText,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: (8).w),
                            _buildAssignmentChangeButton(onPressed: () {}),
                          ],
                        ),
                      ),
                      SizedBox(height: (8).h),

                      // Card 2: Driver S. Murugan
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (12).w,
                          vertical: (10).h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular((12).r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: (36).w,
                                  height: (36).w,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFCFFAFE),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.person_rounded,
                                    color: const Color(0xFF0891B2),
                                    size: (20).sp,
                                  ),
                                ),
                                Positioned(
                                  bottom: -1,
                                  right: -1,
                                  child: Container(
                                    width: (13).w,
                                    height: (13).w,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF16A34A),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: (8).sp,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(width: (10).w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'S. Murugan',
                                    style: GoogleFonts.poppins(
                                      fontSize: (13).sp,
                                      fontWeight: FontWeight.w700,
                                      color: darkText,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '+91 98421 XXXXX',
                                    style: GoogleFonts.poppins(
                                      fontSize: (10.5).sp,
                                      color: subText,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: (8).w),
                            _buildAssignmentChangeButton(onPressed: () {}),
                          ],
                        ),
                      ),
                      SizedBox(height: (10).h),

                      // Notice Banner
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (12).w,
                          vertical: (8).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7FEE7),
                          borderRadius: BorderRadius.circular((10).r),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_rounded,
                              size: (16).sp,
                              color: const Color(0xFF4D7C0F),
                            ),
                            SizedBox(width: (8).w),
                            Expanded(
                              child: Text(
                                'Accepting will instantly confirm the reservation. The traveller will automatically receive full vehicle details and driver contact.',
                                style: GoogleFonts.poppins(
                                  fontSize: (10).sp,
                                  color: const Color(0xFF4D7C0F),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                          SizedBox(height: (10).h),
                        ],
                      ),
                    ),
                  ),

                  // Action Buttons pinned at bottom
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      (16).w,
                      (10).h,
                      (16).w,
                      (20).h + MediaQuery.of(context).padding.bottom,
                    ),
                    child: Row(
                      children: [
                        // Cancel Button
                        Expanded(
                          child: SizedBox(
                            height: (44).h,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFF1F5F9),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular((22).r),
                                ),
                              ),
                              onPressed: () =>
                                  Navigator.of(bottomSheetContext).pop(),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Cancel',
                                  style: GoogleFonts.poppins(
                                    fontSize: (13).sp,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: (12).w),

                        // Confirm & Accept Button (Gradient #03C9DA to #001E2F)
                        Expanded(
                          child: Container(
                            height: (44).h,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF03C9DA),
                                  Color(0xFF001E2F),
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular((22).r),
                            ),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular((22).r),
                                ),
                              ),
                              onPressed: () {
                                if (_isActionInFlight) return;
                                _isActionInFlight = true;
                                context
                                    .read<OwnerDashboardProvider>()
                                    .approveBookingRequest();
                                Navigator.of(bottomSheetContext).pop();
                                _showGifSuccessDialog(
                                  context: context,
                                  message: 'Booking Request Confirmed!',
                                  onComplete: () {
                                    _isActionInFlight = false;
                                    if (mounted) {
                                      context
                                          .read<OwnerDashboardProvider>()
                                          .switchToHome();
                                      Navigator.of(context).pushAndRemoveUntil(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const OwnerHomeScreen(),
                                        ),
                                        (route) => false,
                                      );
                                    }
                                  },
                                );
                              },
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      color: Colors.white,
                                      size: (16).sp,
                                    ),
                                    SizedBox(width: (6).w),
                                    Text(
                                      'Confirm & Accept',
                                      style: GoogleFonts.poppins(
                                        fontSize: (13).sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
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
                  ),
                ],
              ),
            );
      },
    );
  }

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
                  // 1. Vehicle & Occupancy Summary Card
                  _buildVehicleSummaryCard(),

                  SizedBox(height: (18).h),

                  // 2. ROUTE BLUEPRINT Card
                  _buildRouteBlueprintCard(),

                  SizedBox(height: (18).h),

                  // 3. Trip Information Card
                  _buildTripInformationCard(),

                  SizedBox(height: (18).h),

                  // 4. Traveller Details Card
                  _buildTravellerDetailsCard(),

                  SizedBox(height: (18).h),

                  // 5. Payment Summary Card
                  _buildPaymentSummaryCard(),

                  SizedBox(height: (24).h),
                ],
              ),
            ),
          ),

          // Bottom Action Bar: Decline & Accept Buttons
          _buildBottomActionBar(bottomPadding),
        ],
      ),
    );
  }

  /// 1. Vehicle & Occupancy Summary Card
  Widget _buildVehicleSummaryCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        gradient: const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            Colors.white,
            Color(0xFFE8FAFB),
          ],
          stops: [0.65, 1.0],
        ),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Top Row: Vehicle Image + Specs & Verification
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Vehicle Image with 17 SEATS Badge
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Container(
                    width: (100).w,
                    height: (85).h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular((10).r),
                    ),
                    padding: EdgeInsets.all((1).w),
                    child: Center(
                      child: Image.asset(
                        'Assets/traveller_module/home_assets/tembo_image_1.png',
                        fit: BoxFit.fitHeight,
                      ),
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.all((4).w),
                    padding: EdgeInsets.symmetric(
                      horizontal: (5).w,
                      vertical: (1.5).h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B).withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular((4).r),
                    ),
                    child: Text(
                      '17 SEATS',
                      style: GoogleFonts.poppins(
                        fontSize: (7.5).sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: (12).w),

              // Title, Specs, Reg Number & Verified badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tempo Traveller',
                      style: GoogleFonts.poppins(
                        fontSize: (14.5).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      '17 Seats • AC Pushback Luxury',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        fontWeight: FontWeight.w400,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (6).h),
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (2).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular((6).r),
                            border: Border.all(
                              color: const Color(0xFFC7D2FE),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'TN 38 AB 4567',
                            style: GoogleFonts.poppins(
                              fontSize: (9.5).sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF3730A3),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: (4).h),
                    Row(
                      children: [
                        Icon(
                          Icons.verified,
                          size: (13).sp,
                          color: const Color(0xFF059669),
                        ),
                        SizedBox(width: (4).w),
                        Flexible(
                          child: Text(
                            'Assigned & Verified',
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF059669),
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

          SizedBox(height: (14).h),

          // Occupancy Progress Container
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: (10).w,
              vertical: (8).h,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F9FF),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Booked Occupancy',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w600,
                          color: darkText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: (8).w),
                    Flexible(
                      child: Text(
                        '14 / 17 Seats Scanned',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF00A8B5),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (6).h),

                // Progress Indicator Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular((4).r),
                  child: LinearProgressIndicator(
                    value: 14 / 17,
                    backgroundColor: const Color(0xFFE0F2FE),
                    valueColor: const AlwaysStoppedAnimation<Color>(cyanBrand),
                    minHeight: (6).h,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 2. ROUTE BLUEPRINT Card
  Widget _buildRouteBlueprintCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Header: ROUTE BLUEPRINT | Hill Sector 4
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'ROUTE BLUEPRINT',
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    fontWeight: FontWeight.w700,
                    color: subText,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: (8).w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (10).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular((12).r),
                ),
                child: Text(
                  'Hill Sector 4',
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

          // Route Row: Coimbatore (Pickup) -> Distance Circle -> Ooty (Destination)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pickup
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PICKUP',
                      style: GoogleFonts.poppins(
                        fontSize: (9).sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      'Coimbatore',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    Text(
                      'Gandhipuram',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (6).h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular((6).r),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Text(
                        '07:00 AM',
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Distance badge in center
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    Container(
                      width: (34).w,
                      height: (34).w,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0C5A6A),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.navigation_rounded,
                          size: (17).sp,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(height: (5).h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: (5).w,
                          height: (5).w,
                          decoration: const BoxDecoration(
                            color: Color(0xFF00BDD6),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: (22).w,
                          height: (1.5).h,
                          color: const Color(0xFF94A3B8),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: (7).sp,
                          color: const Color(0xFF0C5A6A),
                        ),
                      ],
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      '86 km',
                      style: GoogleFonts.poppins(
                        fontSize: (9.5).sp,
                        fontWeight: FontWeight.w600,
                        color: subText,
                      ),
                    ),
                  ],
                ),
              ),

              // Destination
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'DESTINATION',
                      style: GoogleFonts.poppins(
                        fontSize: (9).sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF94A3B8),
                        letterSpacing: 0.3,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      'Ooty',
                      style: GoogleFonts.poppins(
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    Text(
                      'Charing Cross',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: subText,
                      ),
                    ),
                    SizedBox(height: (6).h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (2).h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular((6).r),
                        border: Border.all(color: const Color(0xFFDBEAFE)),
                      ),
                      child: Text(
                        '10:15 AM EST',
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: (14).h),

          // Hairpin Bends Banner
          Container(
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.landscape_rounded,
                  size: (15).sp,
                  color: const Color(0xFF475569),
                ),
                SizedBox(width: (8).w),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: (10).sp,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF475569),
                        height: 1.35,
                      ),
                      children: const [
                        TextSpan(text: 'Est. '),
                        TextSpan(
                          text: '3 hrs 15 mins',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        TextSpan(
                          text:
                              ' via Mettupalayam Ghats (36 Hairpin Bends)',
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
    );
  }

  /// 3. Trip Information Card (2x2 Grid + Customer Trip Purpose)
  Widget _buildTripInformationCard() {
    String? providerPurpose;
    try {
      providerPurpose = context.watch<BookingProvider>().selectedTripPurpose;
    } on ProviderNotFoundException {
      providerPurpose = null;
    }
    final String? trimmedPurpose =
        (widget.tripPurpose ?? providerPurpose)?.trim();
    final String resolvedPurpose =
        (trimmedPurpose != null && trimmedPurpose.isNotEmpty)
            ? trimmedPurpose
            : 'Not specified';

    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Header: Icon + Title
          Row(
            children: [
              Container(
                width: (28).w,
                height: (28).w,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular((7).r),
                ),
                child: Center(
                  child: Icon(
                    Icons.calendar_month_outlined,
                    color: cyanBrand,
                    size: (16).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Text(
                'Trip Information',
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
            ],
          ),
          SizedBox(height: (12).h),

          // 2x2 Grid
          Row(
            children: [
              Expanded(child: _buildInfoBox('Travel Date', '22 Nov 2026')),
              SizedBox(width: (10).w),
              Expanded(child: _buildInfoBox('Pickup Time', '07:00 AM')),
            ],
          ),
          SizedBox(height: (8).h),
          Row(
            children: [
              Expanded(
                child: _buildInfoBox('Vehicle Capacity', '17 Seats (2+1)'),
              ),
              SizedBox(width: (10).w),
              Expanded(child: _buildInfoBox('Trip Type', 'One Way')),
            ],
          ),
          SizedBox(height: (8).h),
          Row(
            children: [
              Expanded(
                child: _buildInfoBox('Trip Purpose', resolvedPurpose),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (9.5).sp,
              fontWeight: FontWeight.w400,
              color: subText,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Traveller Details Card
  Widget _buildTravellerDetailsCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Header: Icon + Traveller Details + Shield
          Row(
            children: [
              Container(
                width: (30).w,
                height: (30).w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2FE),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.groups_rounded,
                    color: Color(0xFF0284C7),
                    size: (16).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Traveller Details',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w700,
                        color: darkText,
                      ),
                    ),
                    Text(
                      '14 Passengers Manifest',
                      style: GoogleFonts.poppins(
                        fontSize: (10.5).sp,
                        color: subText,
                      ),
                    ),
                  ],
                ),
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: const Color(0xFF94A3B8),
                    size: (20).sp,
                  ),
                  Icon(
                    Icons.check,
                    color: const Color(0xFF94A3B8),
                    size: (11).sp,
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: (14).h),

          // Lead Traveller Box with Call Button
          Container(
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
            decoration: BoxDecoration(
              color: const Color(0xFFF3FFD8),
              borderRadius: BorderRadius.circular((12).r),
              border: Border.all(color: const Color(0xFFE2F5A6), width: 1.0),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rajesh Kumar',
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w700,
                          color: darkText,
                        ),
                      ),
                      SizedBox(height: (1).h),
                      Text(
                        '+91 98421 ***** (Lead Traveller)',
                        style: GoogleFonts.poppins(
                          fontSize: (11).sp,
                          fontWeight: FontWeight.w400,
                          color: subText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: (36).w,
                  height: (36).w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.call_rounded,
                      color: const Color(0xFF16A34A),
                      size: (18).sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 5. Payment Summary Card
  Widget _buildPaymentSummaryCard() {
    return Container(
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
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
          // Header: Icon + Payment Summary + Paid in Full Badge
          Row(
            children: [
              Container(
                width: (28).w,
                height: (28).w,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F7FA),
                  borderRadius: BorderRadius.circular((7).r),
                ),
                child: Center(
                  child: Icon(
                    Icons.payments_outlined,
                    color: cyanBrand,
                    size: (16).sp,
                  ),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: Text(
                  'Payment Summary',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (8).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular((10).r),
                ),
                child: Text(
                  '✓ Paid in Full',
                  style: GoogleFonts.poppins(
                    fontSize: (9.5).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (14).h),

          // Total Contract Value Box
          Container(
            padding: EdgeInsets.all((12).w),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular((12).r),
              border: Border.all(color: const Color(0xFFDCFCE7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Total Contract Value',
                        style: GoogleFonts.poppins(
                          fontSize: (10.5).sp,
                          fontWeight: FontWeight.w400,
                          color: subText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: (6).w),
                    Flexible(
                      child: Text(
                        'Settled to Fleet Escrow',
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (2).h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.currency_rupee_rounded,
                          size: (18).sp,
                          color: Colors.black,
                        ),
                        Text(
                          '12,500',
                          style: GoogleFonts.poppins(
                            fontSize: (20).sp,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(width: (8).w),
                    Flexible(
                      child: Text(
                        'Net to Operator: ₹11,875',
                        style: GoogleFonts.poppins(
                          fontSize: (10).sp,
                          fontWeight: FontWeight.w500,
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
          SizedBox(height: (14).h),

          // Fare breakdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Base Vehicle Hire (86 km slab)',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    color: const Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: (8).w),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.currency_rupee_rounded,
                    size: (12).sp,
                    color: Colors.black,
                  ),
                  Text(
                    '11,000',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: (8).h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Ghat Pass, Tolls & Permit',
                  style: GoogleFonts.poppins(
                    fontSize: (11.5).sp,
                    color: const Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: (8).w),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.currency_rupee_rounded,
                    size: (12).sp,
                    color: Colors.black,
                  ),
                  Text(
                    '1,500',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: (14).h),

          // Download Tax Invoice Pill Button
          Container(
            width: double.infinity,
            height: (38).h,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E8FF),
              borderRadius: BorderRadius.circular((10).r),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  size: (16).sp,
                  color: const Color(0xFF141B2C),
                ),
                SizedBox(width: (6).w),
                Text(
                  'Download Tax Invoice',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF141B2C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Bottom Action Bar: Decline & Accept Buttons (or read-only status once decided)
  Widget _buildBottomActionBar(double bottomPadding) {
    final status = context.watch<OwnerDashboardProvider>().bookingRequestStatus;
    if (status != 'pending') {
      final bool isApproved = status == 'approved';
      return Container(
        key: const ValueKey('owner_booking_decision_banner'),
        padding: EdgeInsets.fromLTRB(
          (16).w,
          (12).h,
          (16).w,
          (12).h + bottomPadding,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(
            top: BorderSide(color: Color(0xFFF1F5F9), width: 1.0),
          ),
        ),
        child: Container(
          width: double.infinity,
          height: (44).h,
          decoration: BoxDecoration(
            color: isApproved
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular((22).r),
          ),
          child: Center(
            child: Text(
              isApproved
                  ? 'Booking Request Approved'
                  : 'Booking Request Declined',
              style: GoogleFonts.poppins(
                fontSize: (13.5).sp,
                fontWeight: FontWeight.w700,
                color: isApproved
                    ? const Color(0xFF15803D)
                    : const Color(0xFFDC2626),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        (16).w,
        (10).h,
        (16).w,
        (12).h + bottomPadding,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: Color(0xFFF1F5F9), width: 1.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (10).r,
            offset: Offset(0, (-3).h),
          ),
        ],
      ),
      child: Row(
        children: [
          // Decline Button (Border removed)
          Expanded(
            child: SizedBox(
              height: (44).h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFF1F2),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((22).r),
                    side: BorderSide.none,
                  ),
                ),
                onPressed: _handleDecline,
                child: Text(
                  '✕ Decline',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFE11D48),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: (12).w),

          // Accept Button (Gradient: #03C9DA -> #001E2F)
          Expanded(
            child: Container(
              height: (44).h,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF03C9DA), Color(0xFF001E2F)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular((22).r),
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((22).r),
                  ),
                ),
                onPressed: _handleAccept,
                child: Text(
                  '✓ Accept',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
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