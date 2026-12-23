import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color subTextColor = Color(0xFF64748B);
  static const Color greenVerified = Color(0xFF10B981);

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: darkTextColor,
            size: (18).sp,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'My Wishlist',
          style: GoogleFonts.poppins(
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
            color: darkTextColor,
          ),
        ),
        centerTitle: false,
      ),
      body: Consumer<WishlistProvider>(
        builder: (context, wishlistProvider, _) {
          final list = wishlistProvider.itemList;

          if (list.isEmpty) {
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: (32).w,
                  vertical: (16).h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: (80).w,
                      height: (80).w,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEFFBFC),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.favorite_border_rounded,
                          size: (40).sp,
                          color: cyanBrand,
                        ),
                      ),
                    ),
                    SizedBox(height: (18).h),
                    Text(
                      'Your Wishlist is Empty',
                      style: GoogleFonts.poppins(
                        fontSize: (17).sp,
                        fontWeight: FontWeight.w700,
                        color: darkTextColor,
                      ),
                    ),
                    SizedBox(height: (8).h),
                    Text(
                      'Tap the heart icon on any tourist bus, tempo traveller, or van to save it here for quick access.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        color: subTextColor,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: (24).h),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cyanBrand,
                        padding: EdgeInsets.symmetric(
                          horizontal: (28).w,
                          vertical: (12).h,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular((22).r),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Text(
                        'Explore Vehicles',
                        style: GoogleFonts.poppins(
                          fontSize: (13.5).sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
              child: ListView.separated(
                padding: EdgeInsets.symmetric(
                  horizontal: (16).w,
                  vertical: (16).h,
                ),
                physics: const BouncingScrollPhysics(),
                itemCount: list.length,
                separatorBuilder: (context, index) => SizedBox(height: (14).h),
            itemBuilder: (context, index) {
              final item = list[index];

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((16).r),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: (8).r,
                      offset: Offset(0, (2).h),
                    ),
                  ],
                ),
                padding: EdgeInsets.all((12).w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Vehicle Image
                    ClipRRect(
                      borderRadius: BorderRadius.circular((12).r),
                      child: SizedBox(
                        width: (96).w,
                        height: (80).h,
                        child: CustomerVehicleModel.buildPhotoWidget(
                          item.vehicle?.primaryPhoto ?? item.imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: () => Container(
                            color: const Color(0xFFF1F5F9),
                            child: const Center(
                              child: Icon(
                                Icons.directions_bus_rounded,
                                color: cyanBrand,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    SizedBox(width: (12).w),

                    // Title + specs + CTA
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: (14).sp,
                                    fontWeight: FontWeight.w700,
                                    color: darkTextColor,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  context
                                      .read<WishlistProvider>()
                                      .removeItem(item);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${item.title} removed from Wishlist',
                                        style: GoogleFonts.poppins(),
                                      ),
                                      duration: const Duration(seconds: 1),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: EdgeInsets.all((4).w),
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    color: const Color(0xFFEF4444),
                                    size: (18).sp,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: (2).h),
                          Row(
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: (13).sp,
                                color: const Color(0xFFFFB800),
                              ),
                              SizedBox(width: (2).w),
                              Text(
                                item.rating,
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                              SizedBox(width: (8).w),
                              Builder(
                                builder: (context) {
                                  CustomerVehicleModel? resolvedVehicle =
                                      item.vehicle;
                                  if (resolvedVehicle == null &&
                                      item.resolvedVehicleId != null) {
                                    try {
                                      resolvedVehicle = context
                                          .read<TravellerHomeProvider>()
                                          .findVehicleById(
                                            item.resolvedVehicleId,
                                          );
                                    } on ProviderNotFoundException {
                                      resolvedVehicle = null;
                                    }
                                  }
                                  final bool isDemoItem =
                                      resolvedVehicle?.isDemo == true;
                                  final bool isVerifiedItem = !isDemoItem &&
                                      resolvedVehicle != null &&
                                      resolvedVehicle.isVerifiedListing;
                                  final Color badgeColor = isVerifiedItem
                                      ? greenVerified
                                      : subTextColor;
                                  final IconData badgeIcon = isDemoItem
                                      ? Icons.info_outline_rounded
                                      : (isVerifiedItem
                                          ? Icons.check_circle_rounded
                                          : Icons.hourglass_top_rounded);
                                  final String badgeLabel = isDemoItem
                                      ? 'Demo'
                                      : (isVerifiedItem
                                          ? 'Verified'
                                          : 'Pending');
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        badgeIcon,
                                        size: (11).sp,
                                        color: badgeColor,
                                      ),
                                      SizedBox(width: (3).w),
                                      Text(
                                        badgeLabel,
                                        style: GoogleFonts.poppins(
                                          fontSize: (10).sp,
                                          fontWeight: FontWeight.w600,
                                          color: badgeColor,
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ],
                          ),
                          SizedBox(height: (4).h),
                          Text(
                            item.specs,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              color: subTextColor,
                            ),
                          ),
                          SizedBox(height: (8).h),
                          GestureDetector(
                            onTap: () {
                              CustomerVehicleModel? linkedVehicle =
                                  item.vehicle;
                              if (linkedVehicle == null &&
                                  item.resolvedVehicleId != null) {
                                try {
                                  linkedVehicle =
                                      Provider.of<TravellerHomeProvider>(
                                    context,
                                    listen: false,
                                  ).findVehicleById(item.resolvedVehicleId);
                                } on ProviderNotFoundException {
                                  linkedVehicle = null;
                                }
                              }
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => VehicleDetailsScreen(
                                    vehicle: linkedVehicle,
                                    initialTitle: linkedVehicle != null &&
                                            linkedVehicle
                                                .vehicleName.isNotEmpty
                                        ? linkedVehicle.vehicleName
                                        : item.title,
                                    initialRating:
                                        linkedVehicle?.rating ?? item.rating,
                                    initialImage: linkedVehicle?.primaryPhoto ??
                                        item.imageAsset,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: (12).w,
                                vertical: (5).h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F6F8),
                                borderRadius: BorderRadius.circular((14).r),
                              ),
                              child: Text(
                                'View Details →',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF007A87),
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
          ),
            ),
          );
        },
      ),
    );
  }
}
