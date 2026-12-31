import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';
import 'package:true_travels/traveller_module/features/destinations/services/destination_distance_service.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Resolves customer pincode from [ProfileProvider] (when available in tree) or
/// [UserProfileService.profile], and computes destination distance using
/// [overrideService] or a provided [DestinationDistanceService].
DestinationDistanceResult resolveCustomerDestinationDistance(
  BuildContext context, {
  required DestinationModel destination,
  DestinationDistanceService? overrideService,
  String? fallbackCustomerPincode,
}) {
  DestinationDistanceService service =
      overrideService ?? const DestinationDistanceService();
  if (overrideService == null) {
    try {
      final provided = Provider.of<DestinationDistanceService>(context);
      service = provided;
    } on ProviderNotFoundException {
      // Fall back to default unbacked service when no provider is registered.
    }
  }

  String customerPincode = fallbackCustomerPincode ?? '';
  try {
    final profilePincode = context.watch<ProfileProvider>().pincode.trim();
    if (profilePincode.isNotEmpty) {
      customerPincode = profilePincode;
    } else if (customerPincode.isEmpty) {
      customerPincode = UserProfileService.profile.value.pincode.trim();
    }
  } on ProviderNotFoundException {
    customerPincode = UserProfileService.profile.value.pincode.trim();
  }

  return service.calculateApproximateDistance(
    customerPincode: customerPincode,
    destinationPincode: destination.referencePincode,
  );
}

/// Shared secondary distance label displayed below destination images and names.
///
/// Renders `'Approx. XX km from your location'` when an approved distance source
/// resolves an actual calculated distance. Otherwise, when
/// [DestinationModel.demoDistanceKm] is configured, renders a clearly marked
/// `'Demo distance'` tag alongside `'XX km from your location'` without
/// claiming it was calculated from the customer's pincode. Falls back to
/// `'Distance unavailable'` when neither source has data.
class DestinationDistanceLabel extends StatelessWidget {
  final DestinationModel destination;
  final DestinationDistanceService? distanceService;
  final double? fontSize;
  final int maxLines;

  const DestinationDistanceLabel({
    super.key,
    required this.destination,
    this.distanceService,
    this.fontSize,
    this.maxLines = 2,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserProfile>(
      valueListenable: UserProfileService.profile,
      builder: (context, profile, _) {
        final result = resolveCustomerDestinationDistance(
          context,
          destination: destination,
          overrideService: distanceService,
          fallbackCustomerPincode: profile.pincode,
        );
        final double effectiveFontSize = fontSize ?? (11).sp;

        if (result.isAvailable) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: (1.5).h),
                child: Icon(
                  Icons.route_rounded,
                  size: (12.5).sp,
                  color: const Color(0xFF0097A7),
                ),
              ),
              SizedBox(width: (4).w),
              Expanded(
                child: Text(
                  result.displayText,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: effectiveFontSize,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0F766E),
                    height: 1.25,
                  ),
                ),
              ),
            ],
          );
        }

        final int? demoKm = destination.demoDistanceKm;
        if (demoKm != null && demoKm > 0) {
          final bool isDark = Theme.of(context).brightness == Brightness.dark;
          final Color badgeBg = isDark
              ? const Color(0xFF1E293B)
              : const Color(0xFFFEF3C7);
          final Color badgeBorder = isDark
              ? const Color(0xFF475569)
              : const Color(0xFFFDE68A);
          final Color badgeText = isDark
              ? const Color(0xFFFDE68A)
              : const Color(0xFF92400E);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (7).w,
                  vertical: (2).h,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular((6).r),
                  border: Border.all(color: badgeBorder),
                ),
                child: Text(
                  'Demo distance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (effectiveFontSize - 1.5).clamp(9.0, 12.0).sp,
                    fontWeight: FontWeight.w600,
                    color: badgeText,
                    height: 1.15,
                  ),
                ),
              ),
              SizedBox(height: (3).h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: (1.5).h),
                    child: Icon(
                      Icons.route_rounded,
                      size: (12.5).sp,
                      color: const Color(0xFF0097A7),
                    ),
                  ),
                  SizedBox(width: (4).w),
                  Expanded(
                    child: Text(
                      '$demoKm km from your location',
                      maxLines: maxLines,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: effectiveFontSize,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF475569),
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: (1.5).h),
              child: Icon(
                Icons.info_outline_rounded,
                size: (12.5).sp,
                color: const Color(0xFF64748B),
              ),
            ),
            SizedBox(width: (4).w),
            Expanded(
              child: Text(
                result.displayText,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: effectiveFontSize,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF64748B),
                  height: 1.25,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

