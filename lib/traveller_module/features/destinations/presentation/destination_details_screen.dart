import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class DestinationDetailsScreen extends StatelessWidget {
  final DestinationModel destination;

  const DestinationDetailsScreen({
    super.key,
    required this.destination,
  });

  static const Color navyText = Color(0xFF0F172A);
  static const Color tealPrimary = Color(0xFF00BDD6);
  static const Color cardBorder = Color(0xFFE2E8F0);

  void _openVehicleDiscovery(BuildContext context) {
    try {
      final homeProvider = context.read<TravellerHomeProvider>();
      homeProvider.clearCatalogCategoryFilter();
      homeProvider.resetFilters();
    } on ProviderNotFoundException {
      // Allow standalone tests without TravellerHomeProvider to push catalog safely
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const VehicleCatalogScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final String? cleanDescription =
        destination.description != null && destination.description!.trim().isNotEmpty
            ? destination.description!.trim()
            : null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leadingWidth: (44).w,
        titleSpacing: 0,
        leading: GestureDetector(
          key: const ValueKey('destination_details_back_button'),
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).maybePop(),
          child: Container(
            padding: EdgeInsets.all((8).w),
            child: Icon(
              Icons.arrow_back,
              color: navyText,
              size: (22).sp,
            ),
          ),
        ),
        title: Text(
          'Destination Details',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            color: navyText,
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB((16).w, (8).h, (16).w, (24).h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Destination Hero Image immediately below AppBar
                  Container(
                    key: const ValueKey('destination_details_hero_card'),
                    width: double.infinity,
                    height: (240).h,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((20).r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: (12).r,
                          offset: Offset(0, (4).h),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular((20).r),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            destination.imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: const Color(0xFF4A708B),
                              child: Icon(
                                Icons.landscape_rounded,
                                size: (48).sp,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: (110).h,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.72),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: (16).w,
                            right: (16).w,
                            bottom: (16).h,
                            child: Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all((6).w),
                                  decoration: BoxDecoration(
                                    color: tealPrimary.withValues(alpha: 0.90),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.location_on_rounded,
                                    size: (16).sp,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: (10).w),
                                Expanded(
                                  child: Text(
                                    destination.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: (22).sp,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: (16).h),

                  // Description Card with Find Vehicles CTA inside
                  Container(
                    key: const ValueKey('destination_details_description'),
                    width: double.infinity,
                    padding: EdgeInsets.all((16).w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular((18).r),
                      border: Border.all(color: cardBorder),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: (8).r,
                          offset: Offset(0, (2).h),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (cleanDescription != null) ...[
                          Text(
                            cleanDescription,
                            style: GoogleFonts.poppins(
                              fontSize: (13.5).sp,
                              height: 1.5,
                              fontWeight: FontWeight.w400,
                              color: navyText,
                            ),
                          ),
                          SizedBox(height: (16).h),
                        ],
                        SizedBox(
                          width: double.infinity,
                          height: (48).h,
                          child: ElevatedButton(
                            key: const ValueKey(
                              'destination_find_vehicles_button',
                            ),
                            onPressed: () => _openVehicleDiscovery(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tealPrimary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.symmetric(horizontal: (16).w),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular((24).r),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.directions_bus_rounded,
                                  color: Colors.white,
                                  size: (20).sp,
                                ),
                                SizedBox(width: (10).w),
                                Flexible(
                                  child: Text(
                                    'Find Vehicles',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: (15).sp,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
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
            ),
          ),
        ),
      ),
    );
  }
}

