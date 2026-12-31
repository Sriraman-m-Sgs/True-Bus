import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Design tokens adapted from the TRUE BUS 3-step website booking experience.
class BookingWebsiteTheme {
  BookingWebsiteTheme._();

  static const Color canvasBg = Color(0xFFEDF7F6);
  static const Color cardBg = Colors.white;
  static const Color darkTeal = Color(0xFF04383F);
  static const Color tealAccent = Color(0xFF0D6E76);
  static const Color tealSummaryTile = Color(0xFFF3FAFA);
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cyanBrandDark = Color(0xFF0097A7);
  static const Color limeCta = Color(0xFFA3EB12);
  static const Color completedPillBg = Color(0xFFE6F9EE);
  static const Color completedPillBorder = Color(0xFFBCEBD0);
  static const Color completedText = Color(0xFF0F6B46);
  static const Color cardBorder = Color(0xFFDCEEEB);
  static const Color inputBorder = Color(0xFFD8E5E3);
  static const Color inputFill = Color(0xFFFAFCFC);
  static const Color mutedText = Color(0xFF64748B);
  static const Color subText = Color(0xFF7A8B99);

  static Color scaffoldBg(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? Theme.of(context).scaffoldBackgroundColor
        : canvasBg;
  }

  static BoxDecoration cardDecoration() {
    return BoxDecoration(
      color: cardBg,
      borderRadius: BorderRadius.circular((18).r),
      border: Border.all(color: cardBorder),
      boxShadow: [
        BoxShadow(
          color: darkTeal.withValues(alpha: 0.05),
          blurRadius: (12).r,
          offset: Offset(0, (3).h),
        ),
      ],
    );
  }
}

/// Horizontal 3-step pill header matching the TRUE BUS website booking flow:
/// `1. Trip Details`, `2. Contact Details`, `3. Review & Confirm`.
class BookingThreeStepHeader extends StatelessWidget {
  final int activeStep; // 1, 2, or 3

  const BookingThreeStepHeader({
    super.key,
    required this.activeStep,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB((16).w, (4).h, (16).w, (8).h),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
        child: Row(
          children: [
            Expanded(
              child: _buildStepPill(
                stepNumber: 1,
                label: '1. Trip Details',
              ),
            ),
            SizedBox(width: (6).w),
            Expanded(
              child: _buildStepPill(
                stepNumber: 2,
                label: '2. Contact Details',
              ),
            ),
            SizedBox(width: (6).w),
            Expanded(
              child: _buildStepPill(
                stepNumber: 3,
                label: '3. Review & Confirm',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPill({
    required int stepNumber,
    required String label,
  }) {
    final bool isActive = activeStep == stepNumber;
    final bool isCompleted = activeStep > stepNumber;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    if (isActive) {
      bgColor = BookingWebsiteTheme.darkTeal;
      borderColor = BookingWebsiteTheme.darkTeal;
      textColor = BookingWebsiteTheme.limeCta;
    } else if (isCompleted) {
      bgColor = BookingWebsiteTheme.completedPillBg;
      borderColor = BookingWebsiteTheme.completedPillBorder;
      textColor = BookingWebsiteTheme.completedText;
    } else {
      bgColor = Colors.white;
      borderColor = BookingWebsiteTheme.cardBorder;
      textColor = BookingWebsiteTheme.mutedText;
    }

    return Container(
      key: ValueKey('booking_step_pill_$stepNumber'),
      height: (36).h,
      padding: EdgeInsets.symmetric(horizontal: (6).w),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: borderColor),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isCompleted) ...[
                Icon(
                  Icons.check_rounded,
                  size: (13).sp,
                  color: textColor,
                ),
                SizedBox(width: (3).w),
              ],
              Text(
                label,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  fontSize: (11).sp,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared website-style top vehicle & summary card used on Steps 1 and 2.
class BookingVehicleSummaryCard extends StatelessWidget {
  final String vehicleTitle;
  final String vehicleImage;
  final String vehicleSpecs;
  final CustomerVehicleModel? vehicle;
  final String? approxKm;
  final String? routeSummary;
  final String? dateSummary;
  final String? passengerSummary;

  const BookingVehicleSummaryCard({
    super.key,
    required this.vehicleTitle,
    required this.vehicleImage,
    required this.vehicleSpecs,
    this.vehicle,
    this.approxKm,
    this.routeSummary,
    this.dateSummary,
    this.passengerSummary,
  });

  bool _isRemoteUrl(String path) {
    final lower = path.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    final String effectiveImage =
        (vehicle?.primaryPhoto ?? '').trim().isNotEmpty
            ? vehicle!.primaryPhoto!.trim()
            : vehicleImage;
    final String rawPrice = (vehicle?.priceText ?? '').trim();
    final String formattedRate = rawPrice.isEmpty
        ? ''
        : (rawPrice.contains('₹') ? rawPrice : '₹$rawPrice / km');
    final String compactRate = rawPrice.isEmpty
        ? 'Quote by Server'
        : (rawPrice.contains('₹') ? rawPrice : '₹$rawPrice/km');
    final String cleanApproxKm = (approxKm ?? '').trim();
    final bool isVerifiedOwner = vehicle?.isDocumentsVerified ?? false;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BookingWebsiteTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Plan your group trip',
            style: GoogleFonts.poppins(
              fontSize: (15.5).sp,
              fontWeight: FontWeight.w700,
              color: BookingWebsiteTheme.darkTeal,
            ),
          ),
          SizedBox(height: (3).h),
          Text(
            'Share your trip details to get a customized quote directly from the vehicle owner.',
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              color: BookingWebsiteTheme.mutedText,
              height: 1.35,
            ),
          ),
          SizedBox(height: (12).h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular((12).r),
                child: SizedBox(
                  width: (84).w,
                  height: (60).h,
                  child: _buildVehicleThumbnail(effectiveImage),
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
                        fontSize: (14).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.darkTeal,
                      ),
                    ),
                    SizedBox(height: (2).h),
                    Text(
                      vehicleSpecs,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        color: BookingWebsiteTheme.mutedText,
                      ),
                    ),
                    SizedBox(height: (4).h),
                    Wrap(
                      spacing: (8).w,
                      runSpacing: (4).h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (formattedRate.isNotEmpty)
                          Text(
                            formattedRate,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w700,
                              color: BookingWebsiteTheme.darkTeal,
                            ),
                          ),
                        if (isVerifiedOwner)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: (13).sp,
                                color: const Color(0xFF0F6B46),
                              ),
                              SizedBox(width: (3).w),
                              Flexible(
                                child: Text(
                                  'Verified Owner',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: (10.5).sp,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF0F6B46),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if ((routeSummary ?? '').isNotEmpty ||
              (dateSummary ?? '').isNotEmpty ||
              (passengerSummary ?? '').isNotEmpty) ...[
            SizedBox(height: (10).h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (8).h),
              decoration: BoxDecoration(
                color: BookingWebsiteTheme.tealSummaryTile,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: BookingWebsiteTheme.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((routeSummary ?? '').isNotEmpty)
                    Text(
                      routeSummary!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        fontWeight: FontWeight.w700,
                        color: BookingWebsiteTheme.darkTeal,
                      ),
                    ),
                  if ((dateSummary ?? '').isNotEmpty ||
                      (passengerSummary ?? '').isNotEmpty)
                    Text(
                      [
                        if ((dateSummary ?? '').isNotEmpty) dateSummary!,
                        if ((passengerSummary ?? '').isNotEmpty)
                          passengerSummary!,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        color: BookingWebsiteTheme.mutedText,
                      ),
                    ),
                ],
              ),
            ),
          ],
          SizedBox(height: (12).h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((12).r),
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
              children: [
                if (cleanApproxKm.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Est. Distance',
                        style: GoogleFonts.poppins(
                          fontSize: (11).sp,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        '$cleanApproxKm km',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: (4).h),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        '20% Advance (after approval)',
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: BookingWebsiteTheme.limeCta,
                        ),
                      ),
                    ),
                    SizedBox(width: (8).w),
                    Flexible(
                      child: Text(
                        compactRate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: GoogleFonts.poppins(
                          fontSize: (11.5).sp,
                          fontWeight: FontWeight.w700,
                          color: BookingWebsiteTheme.limeCta,
                        ),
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

  Widget _buildVehicleThumbnail(String path) {
    if (_isRemoteUrl(path)) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stackTrace) => _fallbackThumb(),
      );
    }
    if (path.trim().isEmpty) {
      return _fallbackThumb();
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stackTrace) => _fallbackThumb(),
    );
  }

  Widget _fallbackThumb() {
    return Container(
      color: const Color(0xFFE6F4F3),
      child: const Center(
        child: Icon(
          Icons.directions_bus_rounded,
          color: BookingWebsiteTheme.darkTeal,
          size: 28,
        ),
      ),
    );
  }
}

/// Reusable light-tinted summary cell used in Step 3 (`Review & Confirm`).
class BookingReviewSummaryTile extends StatelessWidget {
  final String label;
  final String value;

  const BookingReviewSummaryTile({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
      decoration: BoxDecoration(
        color: BookingWebsiteTheme.tealSummaryTile,
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: BookingWebsiteTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (10).sp,
              fontWeight: FontWeight.w500,
              color: BookingWebsiteTheme.mutedText,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            value.trim().isNotEmpty ? value.trim() : '-',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w700,
              color: BookingWebsiteTheme.darkTeal,
            ),
          ),
        ],
      ),
    );
  }
}

