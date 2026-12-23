import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class VehicleCatalogScreen extends StatefulWidget {
  final String? initialCategory;
  final VoidCallback? onBack;

  const VehicleCatalogScreen({
    super.key,
    this.initialCategory,
    this.onBack,
  });

  @override
  State<VehicleCatalogScreen> createState() => _VehicleCatalogScreenState();
}

class _VehicleCatalogScreenState extends State<VehicleCatalogScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color darkTextColor = Color(0xFF1E2022);
  final ScrollController _scrollController = ScrollController();
  String? _lastCategory;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final homeProvider = context.watch<TravellerHomeProvider>();
    final String? activeCategory =
        homeProvider.selectedCatalogCategory ?? widget.initialCategory;
    if (activeCategory != _lastCategory) {
      _lastCategory = activeCategory;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _scrollController.hasClients &&
            _scrollController.offset > 0) {
          _scrollController.jumpTo(0);
        }
      });
    }
    final vehicles = homeProvider.filterVehiclesByCategory(activeCategory);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool useGrid = screenWidth >= 600.0;
    final double textScale =
        MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.6);
    final double cardHeight =
        (280).h + (textScale > 1.15 ? (textScale - 1.15) * 90.0 : 0.0);
    final double systemBottom = MediaQuery.paddingOf(context).bottom;
    final double bottomClearance = widget.onBack != null
        ? math.max((84).h, systemBottom + (16).h)
        : (20).h + systemBottom;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leadingWidth: (42).w,
        titleSpacing: 0,
        leading: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else {
              Navigator.of(context).maybePop();
            }
          },
          child: Container(
            padding: EdgeInsets.all((6).w),
            child: Icon(
              Icons.arrow_back,
              color: darkTextColor,
              size: (24).sp,
            ),
          ),
        ),
        title: Text(
          'Vehicle',
          style: GoogleFonts.poppins(
            color: darkTextColor,
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: (16).w,
                vertical: (4).h,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Available Fleet',
                      style: GoogleFonts.poppins(
                        fontSize: (18).sp,
                        fontWeight: FontWeight.w700,
                        color: darkTextColor,
                      ),
                    ),
                  ),
                  if ((activeCategory != null &&
                          activeCategory.trim().isNotEmpty) ||
                      homeProvider.hasActiveAdvancedFilters)
                    GestureDetector(
                      key: const ValueKey('catalog_active_filter_chip'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        homeProvider.clearCatalogCategoryFilter();
                        homeProvider.resetFilters();
                      },
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: (10).w,
                          vertical: (4).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F7FA),
                          borderRadius: BorderRadius.circular((16).r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              activeCategory != null &&
                                      activeCategory.trim().isNotEmpty
                                  ? activeCategory.trim()
                                  : 'Filtered',
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF007A87),
                              ),
                            ),
                            SizedBox(width: (4).w),
                            Icon(
                              Icons.close_rounded,
                              size: (14).sp,
                              color: const Color(0xFF007A87),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: (8).h),
            Expanded(
              child: vehicles.isEmpty
                  ? _buildEmptyCategoryState(activeCategory)
                  : (useGrid
                      ? GridView.builder(
                          controller: _scrollController,
                          key: const ValueKey('vehicle_catalog_responsive_grid'),
                          physics: const ClampingScrollPhysics(),
                          padding: EdgeInsets.only(
                            left: (16).w,
                            right: (16).w,
                            top: (4).h,
                            bottom: bottomClearance,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: (16).w,
                            mainAxisSpacing: (16).h,
                            mainAxisExtent: cardHeight,
                          ),
                          itemCount: vehicles.length,
                          itemBuilder: (context, index) => _buildVehicleCard(
                            vehicles[index],
                            cardHeight: cardHeight,
                          ),
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          physics: const ClampingScrollPhysics(),
                          padding: EdgeInsets.only(
                            left: (16).w,
                            right: (16).w,
                            top: (4).h,
                            bottom: bottomClearance,
                          ),
                          itemCount: vehicles.length,
                          separatorBuilder: (context, index) =>
                              SizedBox(height: (16).h),
                          itemBuilder: (context, index) {
                            final item = vehicles[index];
                            return _buildVehicleCard(
                              item,
                              cardHeight: cardHeight,
                            );
                          },
                        )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCategoryState(String? activeCategory) {
    final String label = (activeCategory ?? '').trim();
    final bool hasFilters =
        context.read<TravellerHomeProvider>().hasActiveAdvancedFilters;
    return Center(
      key: const ValueKey('vehicle_catalog_empty_state'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: (64).w,
              height: (64).w,
              decoration: const BoxDecoration(
                color: Color(0xFFE0F7FA),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.directions_bus_outlined,
                color: cyanBrand,
                size: (32).sp,
              ),
            ),
            SizedBox(height: (14).h),
            Text(
              label.isNotEmpty
                  ? 'No $label vehicles available'
                  : (hasFilters
                        ? 'No vehicles match selected filters'
                        : 'No vehicles available right now'),
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (15).sp,
                fontWeight: FontWeight.w600,
                color: darkTextColor,
              ),
            ),
            SizedBox(height: (6).h),
            Text(
              hasFilters
                  ? 'Try adjusting your filter selections or view the full fleet.'
                  : 'Try selecting another vehicle category or view the full fleet.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: const Color(0xFF64748B),
              ),
            ),
            if (label.isNotEmpty || hasFilters) ...[
              SizedBox(height: (16).h),
              GestureDetector(
                key: const ValueKey('vehicle_catalog_show_all_button'),
                onTap: () {
                  final provider = context.read<TravellerHomeProvider>();
                  if (label.isNotEmpty) {
                    provider.clearCatalogCategoryFilter();
                  }
                  if (hasFilters) {
                    provider.resetFilters();
                  }
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (18).w,
                    vertical: (10).h,
                  ),
                  decoration: BoxDecoration(
                    color: cyanBrand,
                    borderRadius: BorderRadius.circular((20).r),
                  ),
                  child: Text(
                    'View All Vehicles',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleCard(
    Map<String, dynamic> item, {
    double? cardHeight,
  }) {
    final CustomerVehicleModel vehicle = CustomerVehicleModel.fromMap(item);
    final List<Map<String, String>> tags = vehicle.tags.isNotEmpty
        ? vehicle.tags
        : <Map<String, String>>[
            if (vehicle.seatingCapacity != null)
              {
                'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
                'label': '${vehicle.seatingCapacity} Seater',
              },
            if (vehicle.effectiveHasAc == true)
              {
                'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
                'label': 'AC',
              },
          ];
    final bool isDemo = vehicle.isDemo;
    final String? vehicleCategory = vehicle.category;
    final int? seatingCapacity = vehicle.seatingCapacity;
    final String? description = vehicle.description;
    final List<String>? amenities =
        vehicle.hasExplicitAmenities ? vehicle.amenities : null;
    final String cardImage = vehicle.primaryPhoto ?? (item['image'] as String? ?? '');

    void openVehicleDetails() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VehicleDetailsScreen(
            vehicle: vehicle,
            initialTitle: vehicle.vehicleName,
            initialImage: cardImage,
            initialRating: vehicle.rating ?? '4.5',
            isDemo: isDemo,
            vehicleCategory: vehicleCategory,
            seatingCapacity: seatingCapacity,
            initialDescription: description,
            initialAmenities: amenities,
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: openVehicleDetails,
      child: Container(
        height: cardHeight ?? (280).h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular((18).r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: (8).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((18).r),
        child: Stack(
          children: [
            // Vehicle Background Image
            Positioned.fill(
              child: CustomerVehicleModel.buildPhotoWidget(
                cardImage,
                fit: BoxFit.cover,
                errorBuilder: () => Container(
                  color: const Color(0xFFE2F3F5),
                  child: const Center(
                    child: Icon(
                      Icons.directions_bus_rounded,
                      color: cyanBrand,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),

            // Top-Right Circular Heart Button matching Home Screen
            Positioned(
              top: (10).h,
              right: (10).w,
              child: Consumer<WishlistProvider>(
                builder: (context, wishlistProvider, _) {
                  final String title = vehicle.vehicleName;
                  final String imageAsset = cardImage;
                  final String rating = vehicle.rating ?? '4.5';
                  final String subtitle = vehicle.feature ??
                      vehicle.description ??
                      'Comfortable travel for your group journey.';
                  final String specs = tags.map((t) => t['label']!).join(' · ');
                  final bool isFav = wishlistProvider.isVehicleWishlisted(
                    vehicleId: vehicle.vehicleId,
                    title: title,
                    imageAsset: imageAsset,
                  );

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      wishlistProvider.toggle(
                        WishlistItem(
                          vehicleId: vehicle.vehicleId,
                          title: title,
                          imageAsset: imageAsset,
                          rating: rating,
                          subtitle: subtitle,
                          specs: specs,
                          vehicle: vehicle,
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isFav
                                ? '$title removed from Wishlist'
                                : '$title saved to Wishlist',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          duration: const Duration(milliseconds: 1400),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Container(
                      width: (30).w,
                      height: (30).w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: (4).r,
                            offset: Offset(0, (2).h),
                          ),
                        ],
                      ),
                      child: Center(
                        child: isFav
                            ? Icon(
                                Icons.favorite_rounded,
                                size: (18).sp,
                                color: const Color(0xFFEF4444),
                              )
                            : Image.asset(
                                'Assets/traveller_module/home_assets/hear_icon_2.png',
                                width: (18).w,
                                height: (18).w,
                                fit: BoxFit.contain,
                                alignment: Alignment.center,
                                errorBuilder:
                                    (context, error, stackTrace) =>
                                        Image.asset(
                                  'Assets/traveller_module/home_assets/heart_icon_2.png',
                                  width: (18).w,
                                  height: (18).w,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  errorBuilder:
                                      (context, error, stackTrace) =>
                                          Icon(
                                    Icons.favorite_border_rounded,
                                    size: (18).sp,
                                    color: const Color(0xFF93C403),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Bottom White Info Card
            Positioned(
              left: (8).w,
              right: (8).w,
              bottom: (8).h,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (12).w,
                  vertical: (10).h,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular((14).r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: (8).r,
                      offset: Offset(0, (2).h),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: Title & Rating
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            vehicle.vehicleName,
                            style: GoogleFonts.poppins(
                              fontSize: (16).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: (6).w),
                        if (isDemo)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (8).w,
                              vertical: (3).h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular((10).r),
                              border: Border.all(
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                            child: Text(
                              'Demo',
                              style: GoogleFonts.poppins(
                                fontSize: (10.5).sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFB300),
                                size: 16,
                              ),
                              SizedBox(width: (3).w),
                              Text(
                                vehicle.rating ?? '4.5',
                                style: GoogleFonts.poppins(
                                  fontSize: (12).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                              if (vehicle.reviews != null) ...[
                                SizedBox(width: (3).w),
                                Text(
                                  vehicle.reviews!,
                                  style: GoogleFonts.poppins(
                                    fontSize: (11).sp,
                                    fontWeight: FontWeight.w400,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ],
                          ),
                      ],
                    ),
                    SizedBox(height: (8).h),

                    // Row 2: Specs Tags
                    Wrap(
                      spacing: (6).w,
                      runSpacing: (4).h,
                      children: tags.map((tag) {
                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (4).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular((6).r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                tag['icon']!,
                                width: (13).w,
                                height: (13).w,
                                color: const Color(0xFF00A3B4),
                                fit: BoxFit.contain,
                                errorBuilder: (_, error, stackTrace) => const Icon(
                                  Icons.check_circle_outline,
                                  size: 12,
                                  color: Color(0xFF00A3B4),
                                ),
                              ),
                              SizedBox(width: (4).w),
                              Text(
                                tag['label']!,
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: (10).h),

                    // Row 3: Feature & CTA Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: (vehicle.feature ?? '').isEmpty
                              ? const SizedBox.shrink()
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (vehicle.featureIcon != null)
                                      Image.asset(
                                        vehicle.featureIcon!,
                                        width: (15).w,
                                        height: (15).w,
                                        color: const Color(0xFF00A3B4),
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, error, stackTrace) =>
                                            const Icon(
                                          Icons.music_note_rounded,
                                          size: 14,
                                          color: Color(0xFF00A3B4),
                                        ),
                                      )
                                    else
                                      const Icon(
                                        Icons.directions_bus_outlined,
                                        size: 14,
                                        color: Color(0xFF00A3B4),
                                      ),
                                    SizedBox(width: (5).w),
                                    Flexible(
                                      child: Text(
                                        vehicle.feature!,
                                        style: GoogleFonts.poppins(
                                          fontSize: (11.5).sp,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFF007A87),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        SizedBox(width: (6).w),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: openVehicleDetails,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (14).w,
                              vertical: (7).h,
                            ),
                            decoration: BoxDecoration(
                              color: cyanBrand,
                              borderRadius: BorderRadius.circular((20).r),
                              boxShadow: [
                                BoxShadow(
                                  color: cyanBrand.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'View Details',
                                  style: GoogleFonts.poppins(
                                    fontSize: (11.5).sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: (4).w),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: (13).sp,
                                  color: Colors.white,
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
            ),
          ],
        ),
      ),
      ),
    );
  }
}
