import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/traveller_module/features/destinations/data/demo_destination_data.dart';
import 'package:true_travels/traveller_module/features/destinations/models/destination_model.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/destination_details_screen.dart';
import 'package:true_travels/traveller_module/features/destinations/presentation/popular_destinations_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/profile_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/widgets/curved_bottom_navigation_bar.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/utils/screen_util.dart';

class HomeScreen extends StatefulWidget {
  final int initialIndex;

  const HomeScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Brand Colors
  static const Color cyanBrand = Color(0xFF02B7C7);
  static const Color limeBrand = Color(0xFFB3EF04);
  static const Color darkTextColor = Color(0xFF1E2022);

  static const List<CurvedBottomNavTab> _navTabs = [
    CurvedBottomNavTab(
      label: 'Home',
      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_home_icon.png',
      activeIconAsset: 'Assets/traveller_module/home_assets/dark_home_icon.png',
    ),
    CurvedBottomNavTab(
      label: 'My Booking',
      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_calender_icon.png',
      activeIconAsset: 'Assets/traveller_module/home_assets/dark_calender_icon.png',
    ),
    CurvedBottomNavTab(
      label: 'Vehicle',
      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_van_icon.png',
      activeIconAsset: 'Assets/traveller_module/home_assets/dark_van_icon.png',
    ),
    CurvedBottomNavTab(
      label: 'Profile',
      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_profile_icon.png',
      activeIconAsset: 'Assets/traveller_module/home_assets/dark_profile_icon.png',
    ),
  ];

  late final TextEditingController _searchController;
  TravellerHomeProvider? _homeProvider;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<TravellerHomeProvider>().searchQuery,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TravellerHomeProvider>().setNavIndex(widget.initialIndex);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<TravellerHomeProvider>();
    if (!identical(_homeProvider, provider)) {
      _homeProvider?.removeListener(_syncSearchControllerFromProvider);
      _homeProvider = provider;
      _homeProvider?.addListener(_syncSearchControllerFromProvider);
      _syncSearchControllerFromProvider();
    }
  }

  void _syncSearchControllerFromProvider() {
    final query = _homeProvider?.searchQuery ?? '';
    if (_searchController.text != query) {
      _searchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  void dispose() {
    _homeProvider?.removeListener(_syncSearchControllerFromProvider);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final homeProvider = context.watch<TravellerHomeProvider>();
    final currentNavIndex = homeProvider.currentNavIndex;

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (currentNavIndex != 0) {
          context.read<TravellerHomeProvider>().switchToHome();
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        extendBody: true,
        body: IndexedStack(
          index: currentNavIndex.clamp(0, 3),
          children: [
            // Tab 0: Home UI matching Android Large - 12
            _buildHomeTabContent(),

            // Tab 1: My Booking
            MyEnquiryScreen(
              onBack: () =>
                  context.read<TravellerHomeProvider>().switchToHome(),
            ),

            // Tab 2: Vehicle
            VehicleCatalogScreen(
              onBack: () =>
                  context.read<TravellerHomeProvider>().switchToHome(),
            ),

            // Tab 3: Profile
            ProfileScreen(
              onBack: () =>
                  context.read<TravellerHomeProvider>().switchToHome(),
              onSwitchTab: (index) {
                context
                    .read<TravellerHomeProvider>()
                    .switchProfileActionTab(index);
              },
            ),
          ],
        ),
        bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : _buildBottomNavigationBar(),
      ),
    );
  }

  /// Complete Home Screen matching Figma "Android Large - 12"
  Widget _buildHomeTabContent() {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top Hero Section with Bus Banner & Floating Controls (Increased height & view)
          _buildHeroHeader(statusBarHeight),

          // 2. White Card Body Container overlapping the hero banner
          Transform.translate(
            offset: Offset(0, -(20).h),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular((28).r),
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: ScreenUtil.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  SizedBox(height: (16).h),

                  // "Find Your Travel Vehicle" + Filter Button
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: (18).w),
                    child: _buildFindVehicleHeader(),
                  ),

                  SizedBox(height: (14).h),

                  // Search Bar
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: (18).w),
                    child: _buildSearchBar(),
                  ),

                  SizedBox(height: (22).h),

                  // 4 Vehicle Images Row directly below Search Bar matching Frame
                  _buildSearchDownVehicleRow(),

                  SizedBox(height: (30).h),

                  // "Where To Go" Section with Vehicle Cards Carousel
                  _buildWhereToGoSection(),

                  // Generous space between sections in height
                  SizedBox(height: (48).h),

                  // "Explore by Travel Type" Section
                  _buildExploreTravelTypeSection(),

                  // Generous space between sections in height
                  SizedBox(height: (40).h),

                  // "True Travel Partner Offers" Section
                  _buildPartnerOffersSection(),

                  // Generous space between sections in height
                  SizedBox(height: (40).h),

                  // "Popular Destinations" Section
                  _buildPopularDestinationsSection(),

                  // Generous space between sections in height
                  SizedBox(height: (40).h),

                  // Bottom Adventure Promo Banner filled edge-to-edge right and left
                  _buildBottomPromoBanner(),

                  // Extra bottom clearance so the last banner scrolls completely above the bottom navigation bar
                  SizedBox(height: (95).h),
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

  /// 1. Hero Header Image with Overlay Filter and Floating Action Buttons
  Widget _buildHeroHeader(double statusBarHeight) {
    return SizedBox(
      height: (190).h + statusBarHeight,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Hero Image (Tourist Bus on mountain road)
          Image.asset(
            'Assets/traveller_module/home_assets/home_screen_image.png',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (context, error, stackTrace) => Container(
              color: cyanBrand,
              child: const Center(
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),

          // Gradient / Vignette Overlay Filter Image
          Image.asset(
            'Assets/traveller_module/home_assets/home_screen_overlay.png',
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
          ),

          // Top Floating Action Buttons (Menu Left, Wishlist Right)
          Positioned(
            top: statusBarHeight + (10).h,
            left: (18).w,
            right: (18).w,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Menu Button - white background circle kept at same size, icon increased to 24
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _showQuickMenu,
                  child: Container(
                    width: (36).w,
                    height: (36).w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: (6).r,
                          offset: Offset(0, (2).h),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Center(
                      child: Image.asset(
                        'Assets/traveller_module/home_assets/menu_icon_1.png',
                        width: (24).w,
                        height: (24).w,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                // Wishlist / Heart Button - white background circle kept at same size, icon increased to 24 and centered
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WishlistScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: (36).w,
                    height: (36).w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: (6).r,
                          offset: Offset(0, (2).h),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Center(
                      child: Image.asset(
                        'Assets/traveller_module/home_assets/heart_icon_1.png',
                        width: (24).w,
                        height: (24).w,
                        fit: BoxFit.contain,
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

  /// 2. "Find Your Travel Vehicle" Title & Lime Filter Button
  Widget _buildFindVehicleHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Heading
        Expanded(
          child: Text(
            'Find Your Travel Vehicle',
            style: GoogleFonts.poppins(
              fontSize: (18.5).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
              letterSpacing: -0.3,
            ),
          ),
        ),
        SizedBox(width: (8).w),

        // Lime Filter Button matching Figma
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showFilterBottomSheet(context),
          child: Container(
            width: (46).w,
            height: (24).h,
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (4).h),
            decoration: BoxDecoration(
              color: limeBrand,
              borderRadius: BorderRadius.circular((12).r),
              boxShadow: [
                BoxShadow(
                  color: limeBrand.withValues(alpha: 0.35),
                  blurRadius: (6).r,
                  offset: Offset(0, (2).h),
                ),
              ],
            ),
            child: Center(
              child: Image.asset(
                'Assets/traveller_module/home_assets/filter_icon_1.png',
                width: (16).w,
                height: (16).w,
                fit: BoxFit.contain,
                color: Colors.white,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  size: (16).sp,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 3. Search Bar
  Widget _buildSearchBar() {
    final bool hasQuery = context.select<TravellerHomeProvider, bool>(
      (provider) => provider.searchQuery.isNotEmpty,
    );

    return Container(
      height: (42).h,
      padding: EdgeInsets.symmetric(horizontal: (14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((22).r),
        border: Border.all(
          color: const Color(0xFF7A869A),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset(
            'Assets/traveller_module/home_assets/search_icon_1.png',
            width: (17).w,
            height: (17).w,
            fit: BoxFit.contain,
            color: const Color(0xFF475569),
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.search_rounded,
              color: const Color(0xFF475569),
              size: (19).sp,
            ),
          ),
          SizedBox(width: (10).w),
          Expanded(
            child: TextField(
              key: const ValueKey('home_search_input'),
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                context.read<TravellerHomeProvider>().setSearchQuery(value);
              },
              onSubmitted: (value) {
                context.read<TravellerHomeProvider>().setSearchQuery(value);
              },
              style: GoogleFonts.poppins(
                fontSize: (14).sp,
                color: darkTextColor,
                fontWeight: FontWeight.w500,
              ),
              decoration: AppTheme.borderlessDecoration(
                hintText: 'Search',
                hintStyle: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  color: const Color(0xFF9EABB8),
                  fontWeight: FontWeight.w400,
                ),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (hasQuery) ...[
            SizedBox(width: (6).w),
            GestureDetector(
              key: const ValueKey('home_search_clear_button'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                context.read<TravellerHomeProvider>().clearSearchQuery();
              },
              child: Padding(
                padding: EdgeInsets.all((2).w),
                child: Icon(
                  Icons.close_rounded,
                  size: (18).sp,
                  color: const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 3b. Row of 4 Vehicle Images directly below Search Bar matching Frame
  Widget _buildSearchDownVehicleRow() {
    const categoryMeta = <String, ({String image, String keyName})>{
      TravellerHomeProvider.categoryBus: (
        image: 'Assets/traveller_module/home_assets/topexample_bus_image_1.png',
        keyName: 'home_category_bus',
      ),
      TravellerHomeProvider.categoryTempoTraveller: (
        image: 'Assets/traveller_module/home_assets/topexample_bus_image_2.png',
        keyName: 'home_category_tempo_traveller',
      ),
      TravellerHomeProvider.categoryVan: (
        image: 'Assets/traveller_module/home_assets/topexample_bus_image_3.png',
        keyName: 'home_category_van',
      ),
      TravellerHomeProvider.categoryUrbania: (
        image: 'Assets/traveller_module/home_assets/topexample_bus_image_4.png',
        keyName: 'home_category_urbania',
      ),
    };

    final visibleCategories = context.watch<TravellerHomeProvider>().filteredHomeCategories;
    if (visibleCategories.isEmpty) {
      return const SizedBox.shrink(key: ValueKey('home_categories_empty'));
    }

    Widget buildCategoryTile(
      String category, {
      bool isLast = false,
      double? fixedWidth,
    }) {
      final meta = categoryMeta[category]!;
      final tile = GestureDetector(
        key: ValueKey(meta.keyName),
        behavior: HitTestBehavior.opaque,
        onTap: () {
          context
              .read<TravellerHomeProvider>()
              .selectCategoryAndOpenVehicles(category);
        },
        child: Container(
          margin: EdgeInsets.only(right: isLast ? 0 : (10).w),
          height: (48).h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular((8).r),
            color: const Color(0xFFF1F5F9),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular((8).r),
            child: Image.asset(
              meta.image,
              fit: BoxFit.cover,
              errorBuilder: (_, error, stackTrace) => Container(
                color: const Color(0xFFF1F5F9),
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: cyanBrand,
                  size: (18).sp,
                ),
              ),
            ),
          ),
        ),
      );
      if (fixedWidth != null) {
        return SizedBox(
          width: fixedWidth + (isLast ? 0 : (10).w),
          child: tile,
        );
      }
      return Expanded(child: tile);
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: (18).w),
      child: visibleCategories.length == 4
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int i = 0; i < visibleCategories.length; i++)
                  buildCategoryTile(visibleCategories[i], isLast: i == 3),
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final double itemWidth =
                    ((constraints.maxWidth - ((10).w * 3)) / 4).clamp(
                      48.0,
                      140.0,
                    );
                return Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    for (int i = 0; i < visibleCategories.length; i++)
                      buildCategoryTile(
                        visibleCategories[i],
                        isLast: i == visibleCategories.length - 1,
                        fixedWidth: itemWidth,
                      ),
                  ],
                );
              },
            ),
    );
  }

  /// 4. "Where To Go" Section with Horizontal Carousel of Vehicle Cards
  Widget _buildWhereToGoSection() {
    final homeProvider = context.watch<TravellerHomeProvider>();
    final vehicles = homeProvider.filteredHomeVehicles;
    final bool hasSearchQuery = homeProvider.hasSearchQuery;
    final bool hasAdvancedFilters = homeProvider.hasActiveAdvancedFilters;
    final matchedCategories = hasSearchQuery
        ? TravellerHomeProvider.matchingCategoriesForSearch(
            homeProvider.searchQuery,
          )
        : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Padding(
          padding: EdgeInsets.symmetric(horizontal: (18).w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Where To Go',
                  style: GoogleFonts.poppins(
                    fontSize: (18).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  context.read<TravellerHomeProvider>().setNavIndex(2);
                },
                child: Row(
                  children: [
                    Text(
                      'See More',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF555555),
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: (15).sp,
                      color: const Color(0xFF555555),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: (16).h),

        if (vehicles.isEmpty)
          _buildWhereToGoEmptyState(
            hasSearchQuery: hasSearchQuery,
            hasAdvancedFilters: hasAdvancedFilters,
            matchedCategories: matchedCategories,
          )
        else
          // Horizontal Carousel of Vehicle Cards matching Figma Frame 2147228847
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: (18).w),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < vehicles.length; i++) ...[
                    if (i > 0) SizedBox(width: (15).w),
                    Builder(
                      builder: (context) {
                        final vehicleModel = CustomerVehicleModel.fromMap(
                          vehicles[i],
                        );
                        final resolvedTitle =
                            vehicleModel.vehicleName.isNotEmpty
                                ? vehicleModel.vehicleName
                                : ((vehicles[i]['title'] as String?) ?? '');
                        final resolvedImage = vehicleModel.primaryPhoto ??
                            ((vehicles[i]['image'] as String?) ?? '');
                        final resolvedRating = vehicleModel.rating ??
                            ((vehicles[i]['rating'] as String?) ?? '4.5');
                        final resolvedSubtitle = vehicleModel.description ??
                            (vehicles[i]['subtitle'] as String?) ??
                            'Comfortable group travel for every journey...';
                        final rawFeatures = ((vehicles[i]['features'] as List?) ??
                                const [])
                            .whereType<Map>()
                            .map((f) => Map<String, String>.from(f))
                            .toList(growable: false);
                        final resolvedFeatures = rawFeatures.isNotEmpty
                            ? rawFeatures
                            : vehicleModel.amenities
                                .take(4)
                                .map(
                                  (a) => <String, String>{
                                    'icon': '',
                                    'name': a,
                                  },
                                )
                                .toList(growable: false);

                        return _buildFigmaVehicleCard(
                          vehicle: vehicleModel,
                          imageAsset: resolvedImage,
                          title: resolvedTitle,
                          rating: resolvedRating,
                          subtitle: resolvedSubtitle,
                          isDemo: vehicleModel.isDemo,
                          vehicleCategory: vehicleModel.category,
                          seatingCapacity: vehicleModel.seatingCapacity,
                          amenities: vehicleModel.hasExplicitAmenities
                              ? vehicleModel.amenities
                              : null,
                          features: resolvedFeatures,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWhereToGoEmptyState({
    required bool hasSearchQuery,
    required bool hasAdvancedFilters,
    required List<String> matchedCategories,
  }) {
    final String categoryNote = matchedCategories.isNotEmpty
        ? 'No ${matchedCategories.join(' / ')} vehicles are currently listed. Try clearing your search or checking all vehicles.'
        : 'Try another vehicle name, category, or reset your active search and filters.';

    return Padding(
      key: const ValueKey('home_where_to_go_empty_state'),
      padding: EdgeInsets.symmetric(horizontal: (18).w),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: (18).w, vertical: (20).h),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              color: cyanBrand,
              size: (32).sp,
            ),
            SizedBox(height: (10).h),
            Text(
              'No matching vehicles found',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (14.5).sp,
                fontWeight: FontWeight.w600,
                color: darkTextColor,
              ),
            ),
            SizedBox(height: (4).h),
            Text(
              categoryNote,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: const Color(0xFF64748B),
              ),
            ),
            if (hasSearchQuery || hasAdvancedFilters) ...[
              SizedBox(height: (12).h),
              GestureDetector(
                key: const ValueKey('home_empty_clear_search_button'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final provider = context.read<TravellerHomeProvider>();
                  if (hasSearchQuery) {
                    provider.clearSearchQuery();
                  } else {
                    provider.resetFilters();
                  }
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (16).w,
                    vertical: (8).h,
                  ),
                  decoration: BoxDecoration(
                    color: cyanBrand,
                    borderRadius: BorderRadius.circular((20).r),
                  ),
                  child: Text(
                    hasSearchQuery ? 'Clear Search' : 'Reset Filters',
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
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

  /// Vehicle Card matching Figma layout with features and View Details button (matching Frame 2147228847)
  Widget _buildFigmaVehicleCard({
    CustomerVehicleModel? vehicle,
    required String imageAsset,
    required String title,
    required String rating,
    required String subtitle,
    required List<Map<String, String>> features,
    bool isDemo = false,
    String? vehicleCategory,
    int? seatingCapacity,
    List<String>? amenities,
  }) {
    final String displayImage = vehicle?.primaryPhoto ?? imageAsset;
    final bool isApprovedVerified =
        !isDemo && (vehicle?.isVerifiedListing ?? false);

    void openVehicleDetails() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => VehicleDetailsScreen(
            vehicle: vehicle,
            initialTitle: title,
            initialRating: rating,
            initialImage: displayImage,
            isDemo: isDemo,
            vehicleCategory: vehicleCategory,
            seatingCapacity: seatingCapacity,
            initialDescription:
                vehicle?.description ?? (isDemo ? subtitle : null),
            initialAmenities: amenities,
          ),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: openVehicleDetails,
      child: Container(
      width: (245).w,
      constraints: BoxConstraints(minHeight: (340).h),
      padding: EdgeInsets.fromLTRB((8).w, (8).h, (8).w, (12).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: (18).r,
            spreadRadius: (1).r,
            offset: Offset(0, (6).h),
          ),
          BoxShadow(
            color: const Color(0xFF00BDD6).withValues(alpha: 0.06),
            blurRadius: (8).r,
            spreadRadius: 0,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Vehicle Image with Overlaid Badges and Rounded Corners on all 4 sides
          ClipRRect(
            borderRadius: BorderRadius.circular((15).r),
            child: SizedBox(
              height: (135).h,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomerVehicleModel.buildPhotoWidget(
                    displayImage,
                    fit: BoxFit.cover,
                    errorBuilder: () => Container(
                      color: const Color(0xFFF0F4F8),
                      child: Icon(
                        Icons.directions_bus_rounded,
                        color: cyanBrand,
                        size: (44).sp,
                      ),
                    ),
                  ),

                  // Top-Left Verified / Demo Pill Badge
                  Positioned(
                    top: (8).h,
                    left: (8).w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (8).w,
                        vertical: (4).h,
                      ),
                      decoration: BoxDecoration(
                        color: isApprovedVerified
                            ? const Color(0xFFE8FAF0)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular((12).r),
                        border: Border.all(
                          color: isApprovedVerified
                              ? const Color(0xFF8CE1C2)
                              : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!isApprovedVerified)
                            Icon(
                              isDemo
                                  ? Icons.info_outline_rounded
                                  : Icons.hourglass_top_rounded,
                              size: (11).sp,
                              color: const Color(0xFF475569),
                            )
                          else
                            Image.asset(
                              'Assets/traveller_module/home_assets/verify_icon_1.png',
                              width: (11).w,
                              height: (11).w,
                              fit: BoxFit.contain,
                            ),
                          SizedBox(width: (4).w),
                          Text(
                            isDemo
                                ? 'Demo'
                                : (isApprovedVerified
                                    ? 'Verified'
                                    : 'Verification Pending'),
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: isApprovedVerified
                                  ? const Color(0xFF00965C)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Top-Right Circular Heart Button matching Frame 2147228847 spec
                  Positioned(
                    top: (8).h,
                    right: (8).w,
                    child: Consumer<WishlistProvider>(
                      builder: (context, wishlistProvider, _) {
                        final String? resolvedId = vehicle?.vehicleId;
                        final bool isFav = wishlistProvider.isVehicleWishlisted(
                          vehicleId: resolvedId,
                          title: title,
                          imageAsset: displayImage,
                        );

                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            wishlistProvider.toggle(
                              WishlistItem(
                                vehicleId: resolvedId,
                                title: title,
                                imageAsset: displayImage,
                                rating: rating,
                                subtitle: subtitle,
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
                                  color: Colors.black.withValues(alpha: 0.10),
                                  blurRadius: (6).r,
                                  offset: Offset(0, (2).h),
                                ),
                              ],
                            ),
                            child: Center(
                              child: isFav
                                  ? Icon(
                                      Icons.favorite_rounded,
                                      size: (18).sp,
                                      color: const Color(0xFFC9DE29),
                                    )
                                  : Image.asset(
                                      'Assets/traveller_module/home_assets/hear_icon_2.png',
                                      width: (18).w,
                                      height: (18).w,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Image.asset(
                                        'Assets/traveller_module/home_assets/heart_icon_2.png',
                                        width: (18).w,
                                        height: (18).w,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Icon(
                                          Icons.favorite_border_rounded,
                                          size: (18).sp,
                                          color: const Color(0xFFC9DE29),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(height: (10).h),

          // Title and Rating matching Frame 2147228847
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (15).sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              SizedBox(width: (6).w),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (8).w,
                  vertical: (3.5).h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular((12).r),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 0.8,
                  ),
                ),
                child: isDemo
                    ? Text(
                        'Demo',
                        style: GoogleFonts.poppins(
                          fontSize: (10.5).sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF475569),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(
                            'Assets/traveller_module/home_assets/star_icon_1.png',
                            width: (12).w,
                            height: (12).w,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.star_rounded,
                              size: (13).sp,
                              color: const Color(0xFFFFB800),
                            ),
                          ),
                          SizedBox(width: (4).w),
                          Text(
                            rating,
                            style: GoogleFonts.poppins(
                              fontSize: (11.5).sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),

          SizedBox(height: (6).h),

          // Subtitle: "Comfortable group travel for every journey..."
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w400,
            ),
          ),

          SizedBox(height: (15).h),

          // 2x2 Feature Grid matching Frame 2147228847 (no divider line)
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: features.isNotEmpty
                        ? _buildFeatureItem(
                            iconAsset: features[0]['icon']!,
                            name: features[0]['name']!,
                          )
                        : const SizedBox.shrink(),
                  ),
                  SizedBox(width: (4).w),
                  Expanded(
                    child: features.length > 1
                        ? _buildFeatureItem(
                            iconAsset: features[1]['icon']!,
                            name: features[1]['name']!,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              SizedBox(height: (16).h),
              Row(
                children: [
                  Expanded(
                    child: features.length > 2
                        ? _buildFeatureItem(
                            iconAsset: features[2]['icon']!,
                            name: features[2]['name']!,
                          )
                        : const SizedBox.shrink(),
                  ),
                  SizedBox(width: (4).w),
                  Expanded(
                    child: features.length > 3
                        ? _buildFeatureItem(
                            iconAsset: features[3]['icon']!,
                            name: features[3]['name']!,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: (17).h),

          // "View Details" Pill Button with Cyan Gradient and Circular Arrow
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: openVehicleDetails,
            child: Container(
              height: (38).h,
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: (12).w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF67D8E4),
                    Color(0xFF55C7D5),
                  ],
                ),
                borderRadius: BorderRadius.circular((19).r),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF55C7D5).withValues(alpha: 0.38),
                    blurRadius: (8).r,
                    offset: Offset(0, (3).h),
                  ),
                ],
              ),
              child: Row(
                children: [
                  SizedBox(width: (24).w),
                  Expanded(
                    child: Center(
                      child: Text(
                        'View Details',
                        style: GoogleFonts.poppins(
                          fontSize: (12.5).sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF16444E),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: (25).w,
                    height: (25).w,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: (15).sp,
                        color: const Color(0xFF009AA6),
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
    );
  }

  Widget _buildFeatureItem({required String iconAsset, required String name}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (iconAsset.trim().isNotEmpty)
          Image.asset(
            iconAsset,
            width: (13.5).w,
            height: (13.5).w,
            fit: BoxFit.contain,
            color: const Color(0xFF00A3B4),
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.check_circle_outline,
              size: (13.5).sp,
              color: const Color(0xFF00A3B4),
            ),
          )
        else
          Icon(
            Icons.check_circle_outline,
            size: (13.5).sp,
            color: const Color(0xFF00A3B4),
          ),
        SizedBox(width: (5).w),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              color: const Color(0xFF475569),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  /// 5. "Explore by Travel Type" Section
  Widget _buildExploreTravelTypeSection() {
    final types = [
      {
        'title': 'Family Trips',
        'image': 'Assets/traveller_module/home_assets/fmaily_image_1.png',
        'icon': 'Assets/traveller_module/home_assets/family_icon_1.png',
      },
      {
        'title': 'Group Tours',
        'image': 'Assets/traveller_module/home_assets/group_image_1.png',
        'icon': 'Assets/traveller_module/home_assets/group_icon_1.png',
      },
      {
        'title': 'Weekend\nGetaways',
        'image': 'Assets/traveller_module/home_assets/weekend_image_1.png',
        'icon': 'Assets/traveller_module/home_assets/mountain_icon_1.png',
      },
      {
        'title': 'Devotional\nTour',
        'image': 'Assets/traveller_module/home_assets/temple_image_1.png',
        'icon': 'Assets/traveller_module/home_assets/temple_icon_1.png',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: (18).w),
          child: Text(
            'Explore by Travel Type',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ),
        SizedBox(height: (12).h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: (12).w),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: List.generate(types.length, (index) {
                final item = types[index];
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: index < types.length - 1 ? (5).w : 0,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular((14).r),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: (6).r,
                            offset: Offset(0, (2).h),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Image with Overlapping Circular Icon Badge
                          SizedBox(
                            height: (78).h,
                            child: Stack(
                              alignment: Alignment.topCenter,
                              clipBehavior: Clip.none,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular((13).r),
                                  ),
                                  child: Image.asset(
                                    item['image']!,
                                    width: double.infinity,
                                    height: (64).h,
                                    fit: BoxFit.cover,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            Container(
                                      height: (64).h,
                                      color: const Color(0xFFEDF2F7),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  child: Container(
                                    width: (28).w,
                                    height: (28).w,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                        width: 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.08),
                                          blurRadius: (4).r,
                                          offset: Offset(0, (2).h),
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        item['icon']!,
                                        width: (16).w,
                                        height: (16).w,
                                        color: const Color(0xFF00A3B4),
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Label text
                          Padding(
                            padding: EdgeInsets.only(
                              top: (4).h,
                              bottom: (8).h,
                              left: (4).w,
                              right: (4).w,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item['title']!,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: GoogleFonts.poppins(
                                  fontSize: (12).sp,
                                  fontWeight: FontWeight.w600,
                                  color: darkTextColor,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  /// 6. "True Travel Partner Offers" Section (Increased height, orange first, blue second, orange third, rotating)
  Widget _buildPartnerOffersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: (18).w),
          child: Text(
            'True Travel Partner Offers',
            style: GoogleFonts.poppins(
              fontSize: (18).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ),
        SizedBox(height: (14).h),
        const _PartnerOffersCarousel(),
      ],
    );
  }

  /// 7. "Popular Destinations" Section
  Widget _buildPopularDestinationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: (18).w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Popular Destinations',
                  style: GoogleFonts.poppins(
                    fontSize: (18).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
              GestureDetector(
                key: const ValueKey('home_popular_destinations_see_more'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PopularDestinationsScreen(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    Text(
                      'See More',
                      style: GoogleFonts.poppins(
                        fontSize: (13.5).sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF555555),
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: (15).sp,
                      color: const Color(0xFF555555),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: (12).h),
        SizedBox(
          height: (77).h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: (18).w),
            itemCount: DemoDestinationData.popularDestinations.length,
            separatorBuilder: (_, _) => SizedBox(width: (14).w),
            itemBuilder: (context, index) => _buildDestinationCard(
              destination: DemoDestinationData.popularDestinations[index],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDestinationCard({
    required DestinationModel destination,
  }) {
    return GestureDetector(
      key: ValueKey('home_destination_card_${destination.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DestinationDetailsScreen(destination: destination),
          ),
        );
      },
      child: Container(
      width: (154).w,
      height: (77).h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: (8).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((16).r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              destination.imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFF4A708B),
              ),
            ),
            // Bottom dark gradient overlay for text readability
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: (36).h,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.50),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Location Pin & Destination Title pill with image_border_animate_1 background
            Positioned(
              left: (8).w,
              bottom: (6).h,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (7).w,
                  vertical: (3).h,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular((10).r),
                  image: const DecorationImage(
                    image: AssetImage(
                      'Assets/traveller_module/home_assets/image_border_animate_1.png',
                    ),
                    fit: BoxFit.fill,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'Assets/traveller_module/home_assets/location_icon_1.png',
                      width: (10.5).w,
                      height: (10.5).w,
                      color: Colors.white,
                      fit: BoxFit.contain,
                      errorBuilder: (_, error, stackTrace) => Icon(
                        Icons.location_on,
                        size: (10.5).sp,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: (4).w),
                    Text(
                      destination.name,
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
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

  /// 8. Bottom Adventure Promo Banner (Filled right and left edge-to-edge)
  Widget _buildBottomPromoBanner() {
    return SizedBox(
      width: double.infinity,
      height: (185).h,
      child: Image.asset(
        'Assets/traveller_module/home_assets/home_banner_3.png',
        width: double.infinity,
        height: (185).h,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: double.infinity,
          height: (185).h,
          color: const Color(0xFFD0F0F5),
        ),
      ),
    );
  }


  /// Quick Menu sheet when Menu Button is clicked
  void _showQuickMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular((24).r)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: (20).w, vertical: (16).h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: (40).w,
                    height: (4).h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular((2).r),
                    ),
                  ),
                ),
                SizedBox(height: (16).h),
                Text(
                  'True Bus',
                  style: GoogleFonts.poppins(
                    fontSize: (18).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
                SizedBox(height: (2).h),
                Text(
                  'Explore your travel options',
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    color: const Color(0xFF64748B),
                  ),
                ),
                SizedBox(height: (12).h),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.favorite_rounded, color: Color(0xFF00BDD6)),
                  title: Text(
                    'My Wishlist',
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WishlistScreen(),
                      ),
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.directions_bus_rounded, color: Color(0xFF00BDD6)),
                  title: Text(
                    'Vehicle Fleet',
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.read<TravellerHomeProvider>().setNavIndex(2);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded, color: Color(0xFF00BDD6)),
                  title: Text(
                    'My Bookings & Enquiries',
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkTextColor,
                    ),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.read<TravellerHomeProvider>().setNavIndex(1);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Filter Section Title row with icon and label
  Widget _buildFilterSectionTitle({
    required Widget iconWidget,
    required String title,
  }) {
    return Row(
      children: [
        SizedBox(
          width: (20).w,
          height: (20).w,
          child: Center(child: iconWidget),
        ),
        SizedBox(width: (8).w),
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: (14).sp,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1E2022),
          ),
        ),
      ],
    );
  }

  /// Custom Pill Chip matching reference screenshot
  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: (14).w,
          vertical: (7.5).h,
        ),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFFBFC) : Colors.white,
          borderRadius: BorderRadius.circular((18).r),
          border: Border.all(
            color: isSelected ? const Color(0xFF00BDD6) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.2 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isSelected) ...[
              Icon(
                Icons.check,
                color: const Color(0xFF0097A7),
                size: (13.5).sp,
              ),
              SizedBox(width: (4).w),
            ],
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF008D9B)
                    : const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// App-related filter bottom sheet matching Frame from uploaded image
  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF222222).withValues(alpha: 0.72),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: (8).h),
                  // 1. Top floating circular close button with white radial glow (Assets/traveller_module/home_assets/cross_icon_3.png)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Container(
                      width: (50).w,
                      height: (50).w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.95),
                            Colors.white.withValues(alpha: 0.70),
                            Colors.white.withValues(alpha: 0.30),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.35, 0.70, 1.0],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withValues(alpha: 0.50),
                            blurRadius: (20).r,
                            spreadRadius: (4).r,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Image.asset(
                          'Assets/traveller_module/home_assets/cross_icon_3.png',
                          width: (18).w,
                          height: (18).w,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stackTrace) => Icon(
                            Icons.close_rounded,
                            color: const Color(0xFF16AFC3),
                            size: (18).sp,
                          ),
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: (12).h),

                  // 2. White Card Container
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular((28).r),
                        ),
                      ),
                      padding: EdgeInsets.fromLTRB((20).w, (22).h, (20).w, (24).h),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header: Lime badge + "Filter Vehicles" + "Reset All"
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Lime badge pill with filter icon
                                      Container(
                                        width: (38).w,
                                        height: (20).h,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: (6).w,
                                          vertical: (2.5).h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFAFE01F),
                                          borderRadius: BorderRadius.circular((10).r),
                                        ),
                                        child: Center(
                                          child: Image.asset(
                                            'Assets/traveller_module/home_assets/filter_icon_1.png',
                                            width: (12).w,
                                            height: (12).w,
                                            fit: BoxFit.contain,
                                            color: Colors.white,
                                            errorBuilder: (_, error, stackTrace) => Icon(
                                              Icons.tune_rounded,
                                              color: Colors.white,
                                              size: (12).sp,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: (10).w),
                                      Flexible(
                                        child: Text(
                                          'Filter Vehicles',
                                          style: GoogleFonts.poppins(
                                            fontSize: (16.5).sp,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF1E2022),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: (8).w),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    context
                                        .read<TravellerHomeProvider>()
                                        .resetFilters();
                                    setSheetState(() {});
                                  },
                                  child: Text(
                                    'Reset All',
                                    style: GoogleFonts.poppins(
                                      fontSize: (13).sp,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFFF87171),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                          SizedBox(height: (20).h),

                          // 1. Vehicle Type
                          _buildFilterSectionTitle(
                            iconWidget: Image.asset(
                              'Assets/traveller_module/home_assets/vechile_icon_2.png',
                              width: (18).w,
                              height: (18).w,
                              fit: BoxFit.contain,
                              errorBuilder: (_, error, stackTrace) => Icon(
                                Icons.directions_bus_outlined,
                                color: const Color(0xFF53BEA5),
                                size: (18).sp,
                              ),
                            ),
                            title: 'Vehicle Type',
                          ),
                          SizedBox(height: (10).h),
                          Wrap(
                            spacing: (8).w,
                            runSpacing: (10).h,
                            children: [
                              'All',
                              'Tourist Bus',
                              'Tempo Traveller',
                              'Mini Bus',
                              'Luxury Van',
                            ].map((type) {
                              final homeFilter =
                                  context.read<TravellerHomeProvider>();
                              final isSelected =
                                  homeFilter.selectedVehicleType == type;
                              return _buildFilterChip(
                                label: type,
                                isSelected: isSelected,
                                onTap: () {
                                  homeFilter.applyFilters(
                                    vehicleType: type,
                                    capacity: homeFilter.selectedCapacity,
                                    amenities: homeFilter.selectedAmenities,
                                    fuelType: homeFilter.selectedFuelType,
                                  );
                                  setSheetState(() {});
                                },
                              );
                            }).toList(),
                          ),

                          SizedBox(height: (20).h),

                          // 2. Seating Capacity
                          _buildFilterSectionTitle(
                            iconWidget: Image.asset(
                              'Assets/traveller_module/home_assets/seat_icon_1.png',
                              width: (18).w,
                              height: (18).w,
                              fit: BoxFit.contain,
                              color: const Color(0xFF0284C7),
                              errorBuilder: (_, error, stackTrace) => Icon(
                                Icons.airline_seat_recline_normal_rounded,
                                color: const Color(0xFF0284C7),
                                size: (18).sp,
                              ),
                            ),
                            title: 'Seating Capacity',
                          ),
                          SizedBox(height: (10).h),
                          Wrap(
                            spacing: (8).w,
                            runSpacing: (10).h,
                            children: [
                              'Any',
                              '10-20 Seats',
                              '25-35 Seats',
                              '40-50+ Seats',
                            ].map((cap) {
                              final homeFilter =
                                  context.read<TravellerHomeProvider>();
                              final isSelected =
                                  homeFilter.selectedCapacity == cap;
                              return _buildFilterChip(
                                label: cap,
                                isSelected: isSelected,
                                onTap: () {
                                  homeFilter.applyFilters(
                                    vehicleType: homeFilter.selectedVehicleType,
                                    capacity: cap,
                                    amenities: homeFilter.selectedAmenities,
                                    fuelType: homeFilter.selectedFuelType,
                                  );
                                  setSheetState(() {});
                                },
                              );
                            }).toList(),
                          ),

                          SizedBox(height: (20).h),

                          // 3. Amenities
                          _buildFilterSectionTitle(
                            iconWidget: Image.asset(
                              'Assets/traveller_module/home_assets/different_icon_1.png',
                              width: (18).w,
                              height: (18).w,
                              fit: BoxFit.contain,
                              errorBuilder: (_, error, stackTrace) => Icon(
                                Icons.autorenew_rounded,
                                color: const Color(0xFF10B981),
                                size: (18).sp,
                              ),
                            ),
                            title: 'Amenities',
                          ),
                          SizedBox(height: (10).h),
                          Wrap(
                            spacing: (8).w,
                            runSpacing: (10).h,
                            children: [
                              'All',
                              'Air Conditioned',
                              'Reclining',
                              'Charging',
                              'Luggage Space',
                              'Wi-Fi',
                            ].map((amenity) {
                              final homeFilter =
                                  context.read<TravellerHomeProvider>();
                              final selectedAmenities =
                                  Set<String>.from(homeFilter.selectedAmenities);
                              final isSelected =
                                  selectedAmenities.contains(amenity);
                              return _buildFilterChip(
                                label: amenity,
                                isSelected: isSelected,
                                onTap: () {
                                  if (amenity == 'All') {
                                    selectedAmenities
                                      ..clear()
                                      ..add('All');
                                  } else {
                                    selectedAmenities.remove('All');
                                    if (isSelected) {
                                      selectedAmenities.remove(amenity);
                                      if (selectedAmenities.isEmpty) {
                                        selectedAmenities.add('All');
                                      }
                                    } else {
                                      selectedAmenities.add(amenity);
                                    }
                                  }
                                  homeFilter.applyFilters(
                                    vehicleType: homeFilter.selectedVehicleType,
                                    capacity: homeFilter.selectedCapacity,
                                    amenities: selectedAmenities,
                                    fuelType: homeFilter.selectedFuelType,
                                  );
                                  setSheetState(() {});
                                },
                              );
                            }).toList(),
                          ),

                          SizedBox(height: (20).h),

                          // 4. Fuel Type
                          _buildFilterSectionTitle(
                            iconWidget: Image.asset(
                              'Assets/traveller_module/home_assets/fuel_icon_1.png',
                              width: (18).w,
                              height: (18).w,
                              fit: BoxFit.contain,
                              errorBuilder: (_, error, stackTrace) => Icon(
                                Icons.local_gas_station_outlined,
                                color: const Color(0xFFEF4444),
                                size: (18).sp,
                              ),
                            ),
                            title: 'Fuel Type',
                          ),
                          SizedBox(height: (10).h),
                          Wrap(
                            spacing: (8).w,
                            runSpacing: (10).h,
                            children: [
                              'Any',
                              'Petrol',
                              'Diesel',
                              'CNG',
                              'Electric',
                            ].map((fuel) {
                              final homeFilter =
                                  context.read<TravellerHomeProvider>();
                              final isSelected =
                                  homeFilter.selectedFuelType == fuel;
                              return _buildFilterChip(
                                label: fuel,
                                isSelected: isSelected,
                                onTap: () {
                                  homeFilter.applyFilters(
                                    vehicleType: homeFilter.selectedVehicleType,
                                    capacity: homeFilter.selectedCapacity,
                                    amenities: homeFilter.selectedAmenities,
                                    fuelType: fuel,
                                  );
                                  setSheetState(() {});
                                },
                              );
                            }).toList(),
                          ),

                          SizedBox(height: (18).h),
                        ],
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

  /// 9. Custom Curved Bottom Navigation Bar with smooth animated transition
  Widget _buildBottomNavigationBar() {
    final currentNavIndex = context.select<TravellerHomeProvider, int>(
      (provider) => provider.currentNavIndex,
    );
    return CurvedBottomNavigationBar(
      currentIndex: currentNavIndex.clamp(0, 3),
      onTap: (index) {
        context.read<TravellerHomeProvider>().setNavIndex(index);
      },
      tabs: _navTabs,
    );
  }
}

/// Rotating Partner Offers Carousel
class _PartnerOffersCarousel extends StatefulWidget {
  const _PartnerOffersCarousel();

  @override
  State<_PartnerOffersCarousel> createState() => _PartnerOffersCarouselState();
}

class _PartnerOffersCarouselState extends State<_PartnerOffersCarousel> {
  late final ScrollController _scrollController;
  Timer? _timer;

  // 1: Orange colored image, 2: Traveler blue, 3: Orange colored image (3 rotating items)
  final List<String> _banners = const [
    'Assets/traveller_module/home_assets/home_banner_2.png',
    'Assets/traveller_module/home_assets/home_banner_1.png',
    'Assets/traveller_module/home_assets/home_banner_2.png',
  ];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _startAutoRotate();
  }

  void _startAutoRotate() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted || !_scrollController.hasClients) return;
      final double cardWidth = (320).w + (14).w;
      final double currentOffset = _scrollController.offset;
      int nextIndex = (currentOffset / cardWidth).round() + 1;
      if (nextIndex >= _banners.length) {
        nextIndex = 0;
      }
      final double maxScroll = _scrollController.position.maxScrollExtent;
      final double targetOffset = (nextIndex * cardWidth).clamp(0.0, maxScroll);
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: (170).h,
      child: ListView.separated(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: (18).w),
        itemCount: _banners.length,
        separatorBuilder: (context, index) => SizedBox(width: (14).w),
        itemBuilder: (context, index) {
          return ClipRRect(
            borderRadius: BorderRadius.circular((16).r),
            child: Image.asset(
              _banners[index],
              width: (320).w,
              height: (170).h,
              fit: BoxFit.fill,
              errorBuilder: (context, error, stackTrace) => Container(
                width: (320).w,
                height: (170).h,
                color: const Color(0xFFE2F3F5),
              ),
            ),
          );
        },
      ),
    );
  }
}
