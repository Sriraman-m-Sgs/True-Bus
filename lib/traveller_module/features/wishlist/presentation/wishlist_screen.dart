import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/models/wishlist_models.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

/// Shared heart-button tap handler used by Home, Vehicle Catalog, and Vehicle
/// Details screens. Invokes `API 2526` for authenticated Customers without
/// optimistic updates before backend confirmation.
Future<void> handleWishlistHeartTap(
  BuildContext context,
  WishlistItem item,
) async {
  final wishlistProvider = context.read<WishlistProvider>();
  if (wishlistProvider.isBusOperationInProgress(item.resolvedVehicleId)) {
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final outcome = await wishlistProvider.toggleWishlistItem(item);
  if (!context.mounted || outcome.isDuplicate || outcome.unauthorized) {
    return;
  }
  messenger?.hideCurrentSnackBar();
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        outcome.message,
        style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
      ),
      backgroundColor: outcome.success ? null : const Color(0xFFDC2626),
      duration: const Duration(milliseconds: 1600),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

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

  bool _isCheckingSession = true;
  bool _isCustomerSession = false;
  bool _isOwnerSession = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeWishlist());
  }

  Future<void> _initializeWishlist() async {
    if (!mounted) return;
    final session = await AuthStorageService.readVerifiedSession();
    final token = (session['f_token'] ?? '').trim();
    final cusType = (session['cus_type'] ?? '').trim();
    final cusTypeName = (session['cus_type_name'] ?? '').trim().toLowerCase();
    final isOwner = cusType == '1' || cusTypeName == 'owner';
    final isCustomer = token.isNotEmpty && !isOwner;

    if (!mounted) return;
    setState(() {
      _isCheckingSession = false;
      _isCustomerSession = isCustomer;
      _isOwnerSession = isOwner;
    });

    final wishlistProvider = context.read<WishlistProvider>();
    if (isOwner) {
      wishlistProvider.clearSessionState();
      return;
    }
    if (isCustomer) {
      await wishlistProvider.fetchWishlistView(forceRefresh: true);
    }
  }

  Future<void> _handleRefresh() async {
    if (!_isCustomerSession) return;
    await context.read<WishlistProvider>().fetchWishlistView(forceRefresh: true);
  }

  Future<void> _handleRemoteRemove(WishlistBusItem item) async {
    final wishlistProvider = context.read<WishlistProvider>();
    if (wishlistProvider.isBusOperationInProgress(item.busId)) return;

    final messenger = ScaffoldMessenger.maybeOf(context);
    final outcome = await wishlistProvider.removeFromWishlist(busId: item.busId);
    if (!mounted || outcome.isDuplicate || outcome.unauthorized) return;

    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          outcome.message,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
        ),
        backgroundColor: outcome.success ? null : const Color(0xFFDC2626),
        duration: const Duration(milliseconds: 1600),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openVehicleDetails({
    String? busId,
    CustomerVehicleModel? vehicle,
    required String title,
    required String rating,
    required String imageAsset,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VehicleDetailsScreen(
          busId: busId,
          vehicle: vehicle,
          initialTitle: vehicle != null && vehicle.vehicleName.isNotEmpty
              ? vehicle.vehicleName
              : title,
          initialRating: vehicle?.rating ?? rating,
          initialImage: vehicle?.primaryPhoto ?? imageAsset,
        ),
      ),
    );
    if (!mounted || !_isCustomerSession) return;
    await Future.wait([
      context.read<WishlistProvider>().fetchWishlistIds(forceRefresh: true),
      context.read<WishlistProvider>().fetchWishlistView(forceRefresh: true),
    ]);
  }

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
        title: Consumer<WishlistProvider>(
          builder: (context, wishlistProvider, _) {
            final showCount =
                _isCustomerSession && wishlistProvider.hasLoadedView;
            return Text(
              showCount
                  ? 'My Wishlist (${wishlistProvider.count})'
                  : 'My Wishlist',
              style: GoogleFonts.poppins(
                fontSize: (18).sp,
                fontWeight: FontWeight.w700,
                color: darkTextColor,
              ),
            );
          },
        ),
        centerTitle: false,
      ),
      body: Consumer<WishlistProvider>(
        builder: (context, wishlistProvider, _) {
          if (_isOwnerSession) {
            return _buildEmptyState(
              subtitle:
                  'Wishlist is available for Customer accounts. Switch to a Customer account to save and manage favourite vehicles.',
            );
          }

          if (_isCustomerSession || wishlistProvider.isBackendWishlistMode) {
            if ((_isCheckingSession || wishlistProvider.isLoadingView) &&
                wishlistProvider.remoteItems.isEmpty) {
              return const Center(
                key: ValueKey('wishlist_loading_indicator'),
                child: CircularProgressIndicator(color: cyanBrand),
              );
            }

            if (wishlistProvider.viewError != null &&
                wishlistProvider.remoteItems.isEmpty) {
              return _buildErrorState(wishlistProvider.viewError!);
            }

            final remoteList = wishlistProvider.remoteItems;
            if (remoteList.isEmpty) {
              return RefreshIndicator(
                key: const ValueKey('wishlist_refresh_indicator'),
                color: cyanBrand,
                onRefresh: _handleRefresh,
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: _buildEmptyState(),
                    ),
                  ),
                ),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
                child: RefreshIndicator(
                  key: const ValueKey('wishlist_refresh_indicator'),
                  color: cyanBrand,
                  onRefresh: _handleRefresh,
                  child: ListView.separated(
                    padding: EdgeInsets.symmetric(
                      horizontal: (16).w,
                      vertical: (16).h,
                    ),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: remoteList.length,
                    separatorBuilder: (context, index) =>
                        SizedBox(height: (14).h),
                    itemBuilder: (context, index) => _buildRemoteWishlistCard(
                      remoteList[index],
                      wishlistProvider,
                    ),
                  ),
                ),
              ),
            );
          }

          // Unauthenticated local preview fallback (when no Customer session exists).
          final list = wishlistProvider.itemList;
          if (list.isEmpty) {
            return _buildEmptyState();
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
                itemBuilder: (context, index) => _buildLocalWishlistCard(
                  list[index],
                  wishlistProvider,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({String? subtitle}) {
    return Center(
      key: const ValueKey('wishlist_empty_state'),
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
              subtitle ??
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

  Widget _buildErrorState(String message) {
    return Center(
      key: const ValueKey('wishlist_error_state'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (16).h),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(maxWidth: ScreenUtil.maxContentWidth),
          padding: EdgeInsets.all((20).w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular((16).r),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: (40).sp,
                color: const Color(0xFFDC2626),
              ),
              SizedBox(height: (12).h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w500,
                  color: darkTextColor,
                ),
              ),
              SizedBox(height: (16).h),
              ElevatedButton.icon(
                key: const ValueKey('wishlist_retry_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyanBrand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((20).r),
                  ),
                ),
                onPressed: _handleRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  'Retry',
                  style: GoogleFonts.poppins(
                    fontSize: (13).sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteWishlistCard(
    WishlistBusItem remoteItem,
    WishlistProvider wishlistProvider,
  ) {
    final vehicleModel = remoteItem.toCustomerVehicleModel();
    final isRemoving = wishlistProvider.isBusOperationInProgress(
      remoteItem.busId,
    );
    final ratingText = remoteItem.rating.trim();
    final bool isVerifiedItem = remoteItem.isVerified == true;
    final Color badgeColor = isVerifiedItem ? greenVerified : subTextColor;
    final IconData badgeIcon = isVerifiedItem
        ? Icons.check_circle_rounded
        : Icons.hourglass_top_rounded;
    final String badgeLabel = isVerifiedItem ? 'Verified' : 'Pending';
    final String specsText = remoteItem.specsSummary.isNotEmpty
        ? remoteItem.specsSummary
        : CustomerVehicleModel.resolveDisplayDescription(
            remoteItem.description,
          );

    return Container(
      key: ValueKey('wishlist_card_${remoteItem.busId}'),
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
          ClipRRect(
            borderRadius: BorderRadius.circular((12).r),
            child: SizedBox(
              width: (96).w,
              height: (80).h,
              child: CustomerVehicleModel.buildPhotoWidget(
                remoteItem.coverPhotoUrl,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        remoteItem.busName.isNotEmpty
                            ? remoteItem.busName
                            : remoteItem.busNumber,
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
                      key: ValueKey('wishlist_remove_button_${remoteItem.busId}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: isRemoving
                          ? null
                          : () => _handleRemoteRemove(remoteItem),
                      child: Padding(
                        padding: EdgeInsets.all((4).w),
                        child: isRemoving
                            ? SizedBox(
                                width: (16).sp,
                                height: (16).sp,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFEF4444),
                                ),
                              )
                            : Icon(
                                Icons.favorite_rounded,
                                color: const Color(0xFFEF4444),
                                size: (18).sp,
                              ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: (2).h),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: (8).w,
                  runSpacing: (2).h,
                  children: [
                    if (ratingText.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.star_rounded,
                            size: (13).sp,
                            color: const Color(0xFFFFB800),
                          ),
                          SizedBox(width: (2).w),
                          Text(
                            ratingText,
                            style: GoogleFonts.poppins(
                              fontSize: (11).sp,
                              fontWeight: FontWeight.w700,
                              color: darkTextColor,
                            ),
                          ),
                          if (remoteItem.reviewsCount != null) ...[
                            SizedBox(width: (3).w),
                            Text(
                              '(${remoteItem.reviewsCount})',
                              style: GoogleFonts.poppins(
                                fontSize: (10).sp,
                                color: subTextColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    Row(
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
                    ),
                  ],
                ),
                SizedBox(height: (4).h),
                Text(
                  specsText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (10.5).sp,
                    color: subTextColor,
                  ),
                ),
                SizedBox(height: (8).h),
                GestureDetector(
                  key: ValueKey('wishlist_view_details_${remoteItem.busId}'),
                  onTap: () => _openVehicleDetails(
                    busId: remoteItem.busId,
                    vehicle: vehicleModel,
                    title: remoteItem.busName,
                    rating: ratingText,
                    imageAsset: remoteItem.coverPhotoUrl,
                  ),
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
  }

  Widget _buildLocalWishlistCard(
    WishlistItem item,
    WishlistProvider wishlistProvider,
  ) {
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
                        wishlistProvider.removeItem(item);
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
                        CustomerVehicleModel? resolvedVehicle = item.vehicle;
                        if (resolvedVehicle == null &&
                            item.resolvedVehicleId != null) {
                          try {
                            resolvedVehicle = context
                                .read<TravellerHomeProvider>()
                                .findVehicleById(item.resolvedVehicleId);
                          } on ProviderNotFoundException {
                            resolvedVehicle = null;
                          }
                        }
                        final bool isDemoItem = resolvedVehicle?.isDemo == true;
                        final bool isVerifiedItem = !isDemoItem &&
                            resolvedVehicle != null &&
                            resolvedVehicle.isVerifiedListing;
                        final Color badgeColor =
                            isVerifiedItem ? greenVerified : subTextColor;
                        final IconData badgeIcon = isDemoItem
                            ? Icons.info_outline_rounded
                            : (isVerifiedItem
                                  ? Icons.check_circle_rounded
                                  : Icons.hourglass_top_rounded);
                        final String badgeLabel = isDemoItem
                            ? 'Demo'
                            : (isVerifiedItem ? 'Verified' : 'Pending');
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
                    CustomerVehicleModel? linkedVehicle = item.vehicle;
                    if (linkedVehicle == null &&
                        item.resolvedVehicleId != null) {
                      try {
                        linkedVehicle = Provider.of<TravellerHomeProvider>(
                          context,
                          listen: false,
                        ).findVehicleById(item.resolvedVehicleId);
                      } on ProviderNotFoundException {
                        linkedVehicle = null;
                      }
                    }
                    _openVehicleDetails(
                      vehicle: linkedVehicle,
                      title: item.title,
                      rating: item.rating,
                      imageAsset: item.imageAsset,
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
  }
}
