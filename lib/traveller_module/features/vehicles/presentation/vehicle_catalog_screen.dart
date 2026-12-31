import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/common/navigation/app_route_observer.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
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

class _VehicleCatalogScreenState extends State<VehicleCatalogScreen>
    with WidgetsBindingObserver, RouteAware {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color tealAccentDark = Color(0xFF007A87);
  static const Color darkTextColor = Color(0xFF1E2022);
  static const Color mutedTextColor = Color(0xFF64748B);
  static const Color cardBorderColor = Color(0xFFE2E8F0);
  static const Duration _searchDebounceDuration = Duration(milliseconds: 350);

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();

  Timer? _searchDebounceTimer;
  String? _draftCategory;
  String _draftAcType = 'Any';
  String? _draftSortId;

  String? _lastCategory;
  String? _lastSyncSignature;
  ModalRoute<void>? _subscribedRoute;
  bool _wasInBackground = false;

  bool get _isStandaloneRoute => widget.onBack == null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final homeProvider = context.read<TravellerHomeProvider>();
    _syncDraftStateFromProvider(homeProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialPublicCatalog();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (!identical(_subscribedRoute, route)) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      if (route != null) {
        appRouteObserver.subscribe(this, route);
      }
    }
  }

  String? _activeExternalCategory(TravellerHomeProvider homeProvider) {
    final String? catalogCat = homeProvider.selectedCatalogCategory;
    if (catalogCat != null && catalogCat.trim().isNotEmpty) {
      return catalogCat.trim();
    }
    if (widget.initialCategory != null &&
        widget.initialCategory!.trim().isNotEmpty) {
      return widget.initialCategory!.trim();
    }
    if (homeProvider.selectedVehicleType != 'All') {
      return homeProvider.selectedVehicleType.trim();
    }
    return null;
  }

  String _buildSyncSignature(TravellerHomeProvider homeProvider) {
    final String? activeCategory = _activeExternalCategory(homeProvider);
    return [
      activeCategory ?? '',
      homeProvider.selectedPublicSortId ?? '',
      homeProvider.searchQuery,
      homeProvider.selectedVehicleType,
      homeProvider.selectedAcType,
      homeProvider.selectedCapacity,
      homeProvider.selectedPublicCity ?? '',
      homeProvider.selectedFuelType,
      homeProvider.selectedAmenities.join(','),
    ].join('|');
  }

  void _syncDraftStateFromProvider(TravellerHomeProvider homeProvider) {
    final String? extCategory = _activeExternalCategory(homeProvider);
    _draftCategory = extCategory;
    _draftAcType = homeProvider.selectedAcType;
    _draftSortId = homeProvider.selectedPublicSortId;

    if (_searchController.text != homeProvider.searchQuery) {
      _searchController.text = homeProvider.searchQuery;
      _searchController.selection = TextSelection.collapsed(
        offset: _searchController.text.length,
      );
    }

    final String nextCity = homeProvider.selectedPublicCity ?? '';
    if (_cityController.text != nextCity) {
      _cityController.text = nextCity;
      _cityController.selection = TextSelection.collapsed(
        offset: _cityController.text.length,
      );
    }
  }

  Future<void> _loadInitialPublicCatalog() async {
    final homeProvider = context.read<TravellerHomeProvider>();
    // When mounted inside HomeScreen's IndexedStack while on another tab,
    // HomeScreen manages initial load and refreshes upon tab entry.
    if (!_isStandaloneRoute && homeProvider.currentNavIndex != 2) {
      return;
    }
    try {
      await context
          .read<OwnerVehicleListingProvider>()
          .loadDropdownMasterList();
    } catch (_) {}
    if (!mounted) return;
    try {
      unawaited(context.read<WishlistProvider>().ensureWishlistIdsLoaded());
    } catch (_) {}
    final String? activeCategory = _activeExternalCategory(homeProvider);
    await homeProvider.refreshPublicBuses(category: activeCategory);
  }

  Future<void> _refreshStandaloneCatalog() async {
    if (!mounted || !_isStandaloneRoute) return;
    final homeProvider = context.read<TravellerHomeProvider>();
    try {
      unawaited(
        context.read<WishlistProvider>().fetchWishlistIds(forceRefresh: true),
      );
    } catch (_) {}
    final String? activeCategory = _activeExternalCategory(homeProvider);
    await homeProvider.refreshPublicBuses(category: activeCategory);
  }

  Future<void> _handlePullToRefresh() async {
    final homeProvider = context.read<TravellerHomeProvider>();
    final String? activeCategory = _activeExternalCategory(homeProvider);
    final bool hadVehicles = homeProvider.publicBusModels.isNotEmpty;
    try {
      unawaited(
        context.read<WishlistProvider>().fetchWishlistIds(forceRefresh: true),
      );
    } catch (_) {}
    final bool success = await homeProvider.refreshPublicBuses(
      category: activeCategory,
    );
    if (!mounted || success) return;
    if (hadVehicles && homeProvider.publicBusesError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(homeProvider.publicBusesError!)),
      );
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounceDuration, () {
      if (!mounted) return;
      _commitSearchQuery(value);
    });
  }

  void _commitSearchQuery(String rawQuery) {
    _searchDebounceTimer?.cancel();
    final homeProvider = context.read<TravellerHomeProvider>();
    final String nextQuery = rawQuery.trim();
    if (homeProvider.searchQuery != nextQuery) {
      homeProvider.setSearchQuery(nextQuery);
      _lastSyncSignature = _buildSyncSignature(homeProvider);
      _scrollToTopIfNeeded();
      homeProvider.fetchPublicBuses(
        query: nextQuery,
        category: _activeExternalCategory(homeProvider),
      );
    } else {
      _lastSyncSignature ??= _buildSyncSignature(homeProvider);
    }
  }

  void _clearSearch() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    setState(() {});
    final homeProvider = context.read<TravellerHomeProvider>();
    if (homeProvider.searchQuery.isNotEmpty) {
      homeProvider.clearSearchQuery();
      _lastSyncSignature = _buildSyncSignature(homeProvider);
      _scrollToTopIfNeeded();
      homeProvider.fetchPublicBuses(
        query: '',
        category: _activeExternalCategory(homeProvider),
      );
    }
  }

  void _applyFilters() {
    _searchDebounceTimer?.cancel();
    final homeProvider = context.read<TravellerHomeProvider>();
    final String queryText = _searchController.text.trim();
    if (homeProvider.searchQuery != queryText) {
      homeProvider.setSearchQuery(queryText);
    }

    homeProvider.setCatalogFilters(
      category: _draftCategory,
      acType: _draftAcType,
      city: _cityController.text.trim(),
      sortId: _draftSortId,
    );
    _lastSyncSignature = _buildSyncSignature(homeProvider);
    _scrollToTopIfNeeded();

    homeProvider.fetchPublicBuses(
      query: queryText,
      category: _draftCategory,
      acType: _draftAcType,
      city: _cityController.text.trim(),
      sort: _draftSortId,
    );
  }

  void _resetFilters({bool clearSearch = false}) {
    _searchDebounceTimer?.cancel();
    final homeProvider = context.read<TravellerHomeProvider>();
    setState(() {
      _draftCategory = null;
      _draftAcType = 'Any';
      _draftSortId = null;
      _cityController.clear();
      if (clearSearch) {
        _searchController.clear();
      }
    });
    if (clearSearch && homeProvider.searchQuery.isNotEmpty) {
      homeProvider.clearSearchQuery();
    }
    homeProvider.clearCatalogCategoryFilter();
    homeProvider.resetFilters();
    _lastSyncSignature = _buildSyncSignature(homeProvider);
    _scrollToTopIfNeeded();
    homeProvider.fetchPublicBuses(
      category: null,
      forceRefresh: true,
    );
  }

  void _scrollToTopIfNeeded() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.jumpTo(0);
    }
  }

  List<OwnerListingDropdownOption> _dedupeDropdownOptions(
    List<OwnerListingDropdownOption> entries,
  ) {
    final seen = <String>{};
    final result = <OwnerListingDropdownOption>[];
    for (final entry in entries) {
      final label = entry.label.trim();
      if (label.isEmpty) continue;
      if (seen.add(label.toLowerCase())) {
        result.add(OwnerListingDropdownOption(label: label, id: entry.id));
      }
    }
    return result;
  }

  String _resolveDropdownCategoryValue(
    String? rawCategory,
    List<OwnerListingDropdownOption> options,
  ) {
    final trimmed = rawCategory?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'all' ||
        trimmed.toLowerCase() == 'all categories') {
      return '';
    }
    final lower = trimmed.toLowerCase();
    for (final opt in options) {
      if (opt.label.toLowerCase() == lower ||
          (opt.id?.trim() ?? '') == trimmed) {
        return opt.label;
      }
    }
    if (lower == 'bus') {
      for (final opt in options) {
        if (opt.label.toLowerCase() == 'tourist bus') return opt.label;
      }
    } else if (lower == 'van') {
      for (final opt in options) {
        if (opt.label.toLowerCase() == 'luxury van') return opt.label;
      }
    } else if (lower == 'tempo' || lower == 'traveler') {
      for (final opt in options) {
        if (opt.label.toLowerCase() == 'tempo traveller') return opt.label;
      }
    }
    return '';
  }

  String _resolveDropdownAcValue(
    String? rawAcType,
    List<OwnerListingDropdownOption> options,
  ) {
    final trimmed = rawAcType?.trim() ?? '';
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty || lower == 'any' || lower == 'all') {
      return '';
    }
    for (final opt in options) {
      if (opt.label.toLowerCase() == lower ||
          (opt.id?.trim() ?? '') == trimmed) {
        return opt.label;
      }
    }
    return '';
  }

  @override
  void didPopNext() {
    _refreshStandaloneCatalog();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasInBackground = true;
    } else if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      if (!mounted || !_isStandaloneRoute) return;
      if (ModalRoute.of(context)?.isCurrent == false) return;
      _refreshStandaloneCatalog();
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    appRouteObserver.unsubscribe(this);
    _scrollController.dispose();
    _searchController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);
    final homeProvider = context.watch<TravellerHomeProvider>();
    final String? activeCategory = _activeExternalCategory(homeProvider);
    final String syncSignature = _buildSyncSignature(homeProvider);

    if (_lastSyncSignature != null && _lastSyncSignature != syncSignature) {
      _lastSyncSignature = syncSignature;
      _syncDraftStateFromProvider(homeProvider);
      if (_isStandaloneRoute || homeProvider.currentNavIndex == 2) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          context.read<TravellerHomeProvider>().fetchPublicBuses(
                category: activeCategory,
              );
        });
      }
    } else {
      _lastSyncSignature ??= syncSignature;
    }

    if (activeCategory != _lastCategory) {
      _lastCategory = activeCategory;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToTopIfNeeded();
      });
    }

    final List<CustomerVehicleModel> vehicles = homeProvider.publicBusModels;
    OwnerVehicleListingProvider? listingProvider;
    try {
      listingProvider = context.watch<OwnerVehicleListingProvider>();
    } catch (_) {}

    final bool isSortLoading = listingProvider?.isDropdownLoading ?? false;
    final String? sortError = listingProvider?.dropdownError;
    final List<OwnerListingDropdownOption> categoryEntries =
        _dedupeDropdownOptions(
          OwnerListingDropdownConfig.vehicleCategoryEntries,
        );
    final List<OwnerListingDropdownOption> acTypeEntries =
        _dedupeDropdownOptions(OwnerListingDropdownConfig.acTypeEntries);
    final List<OwnerListingDropdownOption> sortEntries =
        OwnerListingDropdownConfig.sortEntries;

    final double systemBottom = MediaQuery.paddingOf(context).bottom;
    final double bottomClearance = widget.onBack != null
        ? math.max((88).h, systemBottom + (16).h)
        : (24).h + systemBottom;
    final bool canGoBack =
        widget.onBack != null || Navigator.of(context).canPop();

    final bool isActiveTab =
        _isStandaloneRoute || homeProvider.currentNavIndex == 2;

    return TickerMode(
      enabled: isActiveTab,
      child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leadingWidth: canGoBack ? (42).w : (16).w,
        titleSpacing: canGoBack ? 0 : (16).w,
        leading: canGoBack
            ? GestureDetector(
                key: const ValueKey('catalog_back_button'),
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
              )
            : null,
        title: Text(
          'Find Vehicles',
          style: GoogleFonts.poppins(
            color: darkTextColor,
            fontSize: (18).sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            key: const ValueKey('catalog_refresh_button'),
            tooltip: 'Refresh vehicles',
            icon: Icon(
              Icons.refresh_rounded,
              size: (20).sp,
              color: cyanBrand,
            ),
            onPressed: () {
              homeProvider.fetchPublicBuses(
                category: activeCategory,
                forceRefresh: true,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          key: const ValueKey('catalog_refresh_indicator'),
          color: cyanBrand,
          onRefresh: _handlePullToRefresh,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: ScreenUtil.maxContentWidth,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        (16).w,
                        (10).h,
                        (16).w,
                        (10).h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSearchField(),
                          SizedBox(height: (10).h),
                          _buildFilterCard(
                            homeProvider: homeProvider,
                            listingProvider: listingProvider,
                            categoryEntries: categoryEntries,
                            acTypeEntries: acTypeEntries,
                            sortEntries: sortEntries,
                            isSortLoading: isSortLoading,
                            sortError: sortError,
                          ),
                          SizedBox(height: (14).h),
                          _buildResultsHeader(homeProvider, vehicles.length),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (homeProvider.isPublicBusesLoading && vehicles.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildLoadingState(),
                )
              else if (homeProvider.publicBusesError != null &&
                  vehicles.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildErrorState(
                    homeProvider.publicBusesError!,
                    onRetry: () {
                      homeProvider.refreshPublicBuses(
                        category: activeCategory,
                      );
                    },
                  ),
                )
              else if (vehicles.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyCategoryState(activeCategory, homeProvider),
                )
              else ...[
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    (16).w,
                    (2).h,
                    (16).w,
                    bottomClearance,
                  ),
                  sliver: SliverList.separated(
                    itemCount: vehicles.length,
                    separatorBuilder: (_, _) => SizedBox(height: (14).h),
                    itemBuilder: (context, index) => Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: ScreenUtil.maxContentWidth,
                        ),
                        child: _buildVehicleCard(
                          vehicles[index],
                          index: index,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular((14).r),
        border: Border.all(color: cardBorderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (8).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: TextField(
        key: const ValueKey('catalog_search_field'),
        controller: _searchController,
        textInputAction: TextInputAction.search,
        onChanged: _onSearchChanged,
        onSubmitted: _commitSearchQuery,
        style: GoogleFonts.poppins(
          fontSize: (13.5).sp,
          color: darkTextColor,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: 'Search by vehicle name, city or keyword',
          hintStyle: GoogleFonts.poppins(
            fontSize: (12.5).sp,
            color: mutedTextColor,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: (20).sp,
            color: cyanBrand,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  key: const ValueKey('catalog_search_clear_button'),
                  tooltip: 'Clear search',
                  icon: Icon(
                    Icons.close_rounded,
                    size: (18).sp,
                    color: mutedTextColor,
                  ),
                  onPressed: _clearSearch,
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            horizontal: (12).w,
            vertical: (12).h,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterCard({
    required TravellerHomeProvider homeProvider,
    required OwnerVehicleListingProvider? listingProvider,
    required List<OwnerListingDropdownOption> categoryEntries,
    required List<OwnerListingDropdownOption> acTypeEntries,
    required List<OwnerListingDropdownOption> sortEntries,
    required bool isSortLoading,
    required String? sortError,
  }) {
    final String selectedCategoryValue = _resolveDropdownCategoryValue(
      _draftCategory,
      categoryEntries,
    );
    final String selectedAcValue = _resolveDropdownAcValue(
      _draftAcType,
      acTypeEntries,
    );
    final bool hasDraftChanges =
        _draftCategory != null ||
        _draftAcType != 'Any' ||
        _cityController.text.trim().isNotEmpty ||
        _draftSortId != null ||
        homeProvider.hasActiveCatalogFilters;

    return Container(
      key: const ValueKey('catalog_filter_card'),
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorderColor),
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
          Row(
            children: [
              Icon(
                Icons.tune_rounded,
                size: (16).sp,
                color: tealAccentDark,
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: Text(
                  'Filters',
                  style: GoogleFonts.poppins(
                    fontSize: (13.5).sp,
                    fontWeight: FontWeight.w700,
                    color: darkTextColor,
                  ),
                ),
              ),
              if (hasDraftChanges)
                GestureDetector(
                  key: const ValueKey('catalog_reset_filters_button'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _resetFilters(),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: (4).w,
                      vertical: (2).h,
                    ),
                    child: Text(
                      'Reset Filters',
                      style: GoogleFonts.poppins(
                        fontSize: (11.5).sp,
                        fontWeight: FontWeight.w600,
                        color: tealAccentDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: (8).h),
          _buildCategoryDropdown(selectedCategoryValue, categoryEntries),
          SizedBox(height: (8).h),
          LayoutBuilder(
            builder: (context, constraints) {
              final double textScale = MediaQuery.textScalerOf(context)
                  .scale(1.0)
                  .clamp(1.0, 2.0);
              final bool sideBySide =
                  constraints.maxWidth >= 290 && textScale <= 1.25;
              final acWidget = _buildAcTypeDropdown(
                selectedAcValue,
                acTypeEntries,
              );
              final sortWidget = _buildSortField(
                homeProvider: homeProvider,
                listingProvider: listingProvider,
                sortEntries: sortEntries,
                isSortLoading: isSortLoading,
                sortError: sortError,
              );
              if (sideBySide) {
                return Row(
                  children: [
                    Expanded(child: acWidget),
                    SizedBox(width: (8).w),
                    Expanded(child: sortWidget),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  acWidget,
                  SizedBox(height: (8).h),
                  sortWidget,
                ],
              );
            },
          ),
          SizedBox(height: (8).h),
          _buildCityField(),
          SizedBox(height: (10).h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const ValueKey('catalog_apply_filters_button'),
              onPressed: _applyFilters,
              style: ElevatedButton.styleFrom(
                backgroundColor: cyanBrand,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(vertical: (11).h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((12).r),
                ),
              ),
              child: Text(
                'Apply Filters',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _compactFieldDecoration({
    required String label,
    IconData? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.poppins(
        fontSize: (11.5).sp,
        fontWeight: FontWeight.w500,
        color: mutedTextColor,
      ),
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, size: (17).sp, color: tealAccentDark),
      suffixIcon: suffixIcon,
      contentPadding: EdgeInsets.symmetric(
        horizontal: (10).w,
        vertical: (9).h,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular((10).r),
        borderSide: const BorderSide(color: cardBorderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular((10).r),
        borderSide: const BorderSide(color: cardBorderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular((10).r),
        borderSide: const BorderSide(color: cyanBrand, width: 1.3),
      ),
    );
  }

  Widget _buildCategoryDropdown(
    String selectedValue,
    List<OwnerListingDropdownOption> entries,
  ) {
    return DropdownButtonFormField<String>(
      key: const ValueKey('catalog_category_dropdown'),
      initialValue: selectedValue,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: (20).sp,
        color: darkTextColor,
      ),
      style: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        fontWeight: FontWeight.w500,
        color: darkTextColor,
      ),
      decoration: _compactFieldDecoration(
        label: 'Category',
        prefixIcon: Icons.directions_bus_outlined,
      ),
      items: [
        DropdownMenuItem<String>(
          value: '',
          child: Text(
            'All Categories',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (12.5).sp,
              color: darkTextColor,
            ),
          ),
        ),
        ...entries.map(
          (entry) => DropdownMenuItem<String>(
            value: entry.label,
            child: Text(
              entry.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: darkTextColor,
              ),
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _draftCategory = (value == null || value.isEmpty) ? null : value;
        });
      },
    );
  }

  Widget _buildAcTypeDropdown(
    String selectedValue,
    List<OwnerListingDropdownOption> entries,
  ) {
    return DropdownButtonFormField<String>(
      key: const ValueKey('catalog_ac_type_dropdown'),
      initialValue: selectedValue,
      isExpanded: true,
      icon: Icon(
        Icons.keyboard_arrow_down_rounded,
        size: (19).sp,
        color: darkTextColor,
      ),
      style: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        fontWeight: FontWeight.w500,
        color: darkTextColor,
      ),
      decoration: _compactFieldDecoration(
        label: 'AC Type',
      ),
      items: [
        DropdownMenuItem<String>(
          value: '',
          child: Text(
            'All',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: (12.5).sp,
              color: darkTextColor,
            ),
          ),
        ),
        ...entries.map(
          (entry) => DropdownMenuItem<String>(
            value: entry.label,
            child: Text(
              entry.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: darkTextColor,
              ),
            ),
          ),
        ),
      ],
      onChanged: (value) {
        setState(() {
          _draftAcType = (value == null || value.isEmpty) ? 'Any' : value;
        });
      },
    );
  }

  Widget _buildSortField({
    required TravellerHomeProvider homeProvider,
    required OwnerVehicleListingProvider? listingProvider,
    required List<OwnerListingDropdownOption> sortEntries,
    required bool isSortLoading,
    required String? sortError,
  }) {
    if (isSortLoading && sortEntries.isEmpty) {
      return InputDecorator(
        key: const ValueKey('catalog_sort_loading'),
        decoration: _compactFieldDecoration(label: 'Sort By'),
        child: Row(
          children: [
            SizedBox(
              width: (12).w,
              height: (12).w,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: cyanBrand,
              ),
            ),
            SizedBox(width: (6).w),
            Expanded(
              child: Text(
                'Loading...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  color: mutedTextColor,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (sortEntries.isEmpty && sortError != null) {
      return GestureDetector(
        key: const ValueKey('catalog_sort_retry_button'),
        behavior: HitTestBehavior.opaque,
        onTap: listingProvider == null
            ? null
            : () => listingProvider.loadDropdownMasterList(forceRefresh: true),
        child: InputDecorator(
          decoration: _compactFieldDecoration(label: 'Sort By').copyWith(
            fillColor: const Color(0xFFFEF2F2),
          ),
          child: Row(
            children: [
              Icon(
                Icons.refresh_rounded,
                size: (15).sp,
                color: const Color(0xFFDC2626),
              ),
              SizedBox(width: (4).w),
              Expanded(
                child: Text(
                  'Retry Sort',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (sortEntries.isEmpty) {
      return PopupMenuButton<String>(
        key: const ValueKey('catalog_sort_empty_button'),
        onSelected: (value) {
          if (value == '__retry__' && listingProvider != null) {
            listingProvider.loadDropdownMasterList(forceRefresh: true);
          } else if (value == '') {
            setState(() => _draftSortId = null);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem<String>(
            value: '',
            child: Text('Default Order'),
          ),
          const PopupMenuItem<String>(
            enabled: false,
            value: '__empty__',
            child: Text('No sort options available'),
          ),
          if (listingProvider != null)
            const PopupMenuItem<String>(
              value: '__retry__',
              child: Text('Reload sort options'),
            ),
        ],
        child: InputDecorator(
          decoration: _compactFieldDecoration(label: 'Sort By'),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Default Order',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w500,
                    color: darkTextColor,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: (19).sp,
                color: darkTextColor,
              ),
            ],
          ),
        ),
      );
    }

    String selectedSortLabel = 'Default Order';
    if (_draftSortId != null) {
      for (final entry in sortEntries) {
        final value = entry.id ?? entry.label;
        if (value == _draftSortId || entry.label == _draftSortId) {
          selectedSortLabel = entry.label;
          break;
        }
      }
    }

    return PopupMenuButton<String>(
      key: const ValueKey('catalog_sort_button'),
      onSelected: (sortId) {
        setState(() {
          _draftSortId = sortId.isEmpty ? null : sortId;
        });
      },
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: '',
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Default Order',
                  style: GoogleFonts.poppins(
                    fontWeight: _draftSortId == null
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (_draftSortId == null)
                Icon(Icons.check_rounded, size: (16).sp, color: cyanBrand),
            ],
          ),
        ),
        ...sortEntries.map((entry) {
          final value = entry.id ?? entry.label;
          final isSelected = _draftSortId == value;
          return PopupMenuItem<String>(
            value: value,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.label,
                    style: GoogleFonts.poppins(
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, size: (16).sp, color: cyanBrand),
              ],
            ),
          );
        }),
      ],
      child: InputDecorator(
        decoration: _compactFieldDecoration(label: 'Sort By'),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedSortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w500,
                  color: darkTextColor,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: (19).sp,
              color: darkTextColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCityField() {
    return TextField(
      key: const ValueKey('catalog_city_input'),
      controller: _cityController,
      textInputAction: TextInputAction.done,
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => _applyFilters(),
      style: GoogleFonts.poppins(
        fontSize: (12.5).sp,
        fontWeight: FontWeight.w500,
        color: darkTextColor,
      ),
      decoration: _compactFieldDecoration(
        label: 'City',
        prefixIcon: Icons.location_city_outlined,
        suffixIcon: _cityController.text.isNotEmpty
            ? IconButton(
                key: const ValueKey('catalog_city_clear_button'),
                tooltip: 'Clear city',
                icon: Icon(
                  Icons.close_rounded,
                  size: (16).sp,
                  color: mutedTextColor,
                ),
                onPressed: () {
                  setState(() => _cityController.clear());
                },
              )
            : null,
      ).copyWith(hintText: 'Enter city (e.g. Coimbatore)'),
    );
  }

  Widget _buildResultsHeader(
    TravellerHomeProvider homeProvider,
    int loadedCount,
  ) {
    final bool showCount = homeProvider.hasLoadedPublicBuses;
    final int resultCount = homeProvider.publicBusesCount > 0 || loadedCount == 0
        ? homeProvider.publicBusesCount
        : loadedCount;

    return Row(
      children: [
        Expanded(
          child: Text(
            'Available Vehicles',
            style: GoogleFonts.poppins(
              fontSize: (17).sp,
              fontWeight: FontWeight.w700,
              color: darkTextColor,
            ),
          ),
        ),
        if (showCount)
          Container(
            key: const ValueKey('catalog_results_count'),
            padding: EdgeInsets.symmetric(
              horizontal: (10).w,
              vertical: (4).h,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F7FA),
              borderRadius: BorderRadius.circular((14).r),
            ),
            child: Text(
              '$resultCount ${resultCount == 1 ? 'vehicle' : 'vehicles'}',
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w600,
                color: tealAccentDark,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Center(
      key: const ValueKey('public_buses_loading'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (32).h),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sync_rounded, color: cyanBrand, size: (22).sp),
            SizedBox(width: (10).w),
            Flexible(
              child: Text(
                'Loading available vehicles...',
                style: GoogleFonts.poppins(
                  fontSize: (13).sp,
                  fontWeight: FontWeight.w500,
                  color: darkTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(
    String message, {
    required VoidCallback onRetry,
  }) {
    return Center(
      key: const ValueKey('public_buses_error_card'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (32).h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: const Color(0xFFEF4444),
              size: (36).sp,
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
            SizedBox(height: (14).h),
            ElevatedButton.icon(
              key: const ValueKey('public_buses_retry_button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              label: Text(
                'Retry',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: cyanBrand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular((20).r),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCategoryState(
    String? activeCategory,
    TravellerHomeProvider homeProvider,
  ) {
    final String label = (activeCategory ?? '').trim();
    final bool hasAnyFilter =
        homeProvider.hasActiveCatalogFilters || homeProvider.hasSearchQuery;
    return Center(
      key: const ValueKey('vehicle_catalog_empty_state'),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: (24).w, vertical: (32).h),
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
                  : (hasAnyFilter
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
              hasAnyFilter
                  ? 'Try adjusting your search or filter selections.'
                  : 'Try refreshing or checking back later.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedTextColor,
              ),
            ),
            if (hasAnyFilter) ...[
              SizedBox(height: (16).h),
              ElevatedButton(
                key: const ValueKey('vehicle_catalog_show_all_button'),
                onPressed: () => _resetFilters(clearSearch: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cyanBrand,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: (18).w,
                    vertical: (10).h,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular((20).r),
                  ),
                ),
                child: Text(
                  'View All Vehicles',
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w600,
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
    CustomerVehicleModel vehicle, {
    required int index,
  }) {
    final bool isDemo = vehicle.isDemo;
    final String? vehicleCategory = vehicle.category;
    final int? seatingCapacity = vehicle.seatingCapacity;
    final String? description = vehicle.description;
    final List<String>? amenities =
        vehicle.hasExplicitAmenities ? vehicle.amenities : null;
    final String cardImage = vehicle.primaryPhoto ?? '';
    final String? regNumber = vehicle.regNumber;
    final String locationText = vehicle.serviceAreas.join(', ');
    final String? rating = vehicle.rating;
    final String? priceText = vehicle.priceText;
    final bool isVerified = !isDemo && vehicle.isVerifiedListing;

    final String? acStatusLabel = vehicle.effectiveHasAc == null
        ? vehicle.acFacilityType
        : (vehicle.effectiveHasAc! ? 'AC' : 'Non-AC');

    final List<Map<String, String>> tags = vehicle.tags.isNotEmpty
        ? vehicle.tags
        : <Map<String, String>>[
            if (vehicle.seatingCapacity != null)
              {
                'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
                'label': '${vehicle.seatingCapacity} Seater',
              },
            if (acStatusLabel != null && acStatusLabel.trim().isNotEmpty)
              {
                'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
                'label': acStatusLabel.trim(),
              },
          ];

    void openVehicleDetails() {
      final navigator = Navigator.of(context);
      final hasRouteObserver =
          navigator.widget.observers.contains(appRouteObserver);
      final routeFuture = navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => VehicleDetailsScreen(
            busId: vehicle.vehicleId,
            vehicle: vehicle,
            initialTitle: vehicle.vehicleName,
            initialImage: cardImage,
            initialRating: vehicle.rating,
            isDemo: isDemo,
            vehicleCategory: vehicleCategory,
            seatingCapacity: seatingCapacity,
            initialDescription: description,
            initialAmenities: amenities,
          ),
        ),
      );
      if (_isStandaloneRoute && !hasRouteObserver) {
        routeFuture.then((_) => _refreshStandaloneCatalog());
      }
    }

    return GestureDetector(
      key: ValueKey('catalog_vehicle_card_${vehicle.vehicleId ?? index}'),
      behavior: HitTestBehavior.opaque,
      onTap: openVehicleDetails,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: cardBorderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: (10).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Vehicle Image + Verification/Demo Badge + Wishlist Heart
            SizedBox(
              height: (148).h,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomerVehicleModel.buildPhotoWidget(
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
                  Positioned(
                    top: (10).h,
                    left: (10).w,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: (9).w,
                        vertical: (4).h,
                      ),
                      decoration: BoxDecoration(
                        color: isVerified
                            ? const Color(0xFFE8FAF0)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular((12).r),
                        border: Border.all(
                          color: isVerified
                              ? const Color(0xFF8CE1C2)
                              : const Color(0xFFCBD5E1),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isDemo
                                ? Icons.info_outline_rounded
                                : (isVerified
                                    ? Icons.verified_rounded
                                    : Icons.hourglass_top_rounded),
                            size: (12).sp,
                            color: isVerified
                                ? const Color(0xFF00965C)
                                : const Color(0xFF475569),
                          ),
                          SizedBox(width: (4).w),
                          Text(
                            isDemo
                                ? 'Demo'
                                : (isVerified
                                    ? 'Verified'
                                    : 'Verification Pending'),
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: isVerified
                                  ? const Color(0xFF00965C)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: (10).h,
                    right: (10).w,
                    child: Consumer<WishlistProvider>(
                      builder: (context, wishlistProvider, _) {
                        final String title = vehicle.vehicleName;
                        final String imageAsset = cardImage;
                        final String ratingVal = vehicle.rating ?? '';
                        final String subtitle =
                            vehicle.feature ?? vehicle.displayDescription;
                        final String specs =
                            tags.map((t) => t['label']!).join(' · ');
                        final bool isFav = wishlistProvider.isVehicleWishlisted(
                          vehicleId: vehicle.vehicleId,
                          title: title,
                          imageAsset: imageAsset,
                        );
                        final bool isInFlight = wishlistProvider
                            .isBusOperationInProgress(vehicle.vehicleId);

                        return GestureDetector(
                          key: ValueKey(
                            'catalog_vehicle_heart_${vehicle.vehicleId ?? title}',
                          ),
                          behavior: HitTestBehavior.opaque,
                          onTap: isInFlight
                              ? () {}
                              : () => handleWishlistHeartTap(
                                    context,
                                    WishlistItem(
                                      vehicleId: vehicle.vehicleId,
                                      title: title,
                                      imageAsset: imageAsset,
                                      rating: ratingVal,
                                      subtitle: subtitle,
                                      specs: specs,
                                      vehicle: vehicle,
                                    ),
                                  ),
                          child: Container(
                            width: (32).w,
                            height: (32).w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.14),
                                  blurRadius: (6).r,
                                  offset: Offset(0, (2).h),
                                ),
                              ],
                            ),
                            child: Center(
                              child: isInFlight
                                  ? SizedBox(
                                      width: (14).sp,
                                      height: (14).sp,
                                      child: const CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF93C403),
                                      ),
                                    )
                                  : isFav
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
                ],
              ),
            ),

            // 2. Details Section
            Padding(
              padding: EdgeInsets.all((14).w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Vehicle Name + Actual Rating (only when present)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          vehicle.vehicleName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (15.5).sp,
                            fontWeight: FontWeight.w700,
                            color: darkTextColor,
                          ),
                        ),
                      ),
                      if (rating != null && rating.trim().isNotEmpty) ...[
                        SizedBox(width: (8).w),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (3).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular((10).r),
                            border: Border.all(
                              color: const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                color: const Color(0xFFFFB300),
                                size: (14).sp,
                              ),
                              SizedBox(width: (3).w),
                              Text(
                                rating.trim(),
                                style: GoogleFonts.poppins(
                                  fontSize: (11.5).sp,
                                  fontWeight: FontWeight.w700,
                                  color: darkTextColor,
                                ),
                              ),
                              if (vehicle.reviews != null &&
                                  vehicle.reviews!.trim().isNotEmpty) ...[
                                SizedBox(width: (3).w),
                                Text(
                                  vehicle.reviews!.trim(),
                                  style: GoogleFonts.poppins(
                                    fontSize: (10.5).sp,
                                    color: mutedTextColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),

                  // Location & Registration Number (if available)
                  if (locationText.isNotEmpty ||
                      (regNumber != null && regNumber.trim().isNotEmpty)) ...[
                    SizedBox(height: (6).h),
                    Wrap(
                      spacing: (10).w,
                      runSpacing: (4).h,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (locationText.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: (14).sp,
                                color: tealAccentDark,
                              ),
                              SizedBox(width: (3).w),
                              Flexible(
                                child: Text(
                                  locationText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: (11.5).sp,
                                    color: mutedTextColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        if (regNumber != null && regNumber.trim().isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: (8).w,
                              vertical: (2).h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular((8).r),
                              border: Border.all(color: cardBorderColor),
                            ),
                            child: Text(
                              regNumber.trim(),
                              style: GoogleFonts.poppins(
                                fontSize: (11).sp,
                                fontWeight: FontWeight.w600,
                                color: darkTextColor,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],

                  // Vehicle Description (with common Customer fallback)
                  SizedBox(height: (8).h),
                  Text(
                    vehicle.displayDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: (12).sp,
                      color: const Color(0xFF475569),
                      height: 1.35,
                    ),
                  ),

                  // Specs Chips: Seating Capacity, AC/Non-AC, Manufacturing Year
                  if (vehicle.seatingCapacity != null ||
                      (acStatusLabel != null &&
                          acStatusLabel.trim().isNotEmpty) ||
                      vehicle.mfgYear != null) ...[
                    SizedBox(height: (10).h),
                    Wrap(
                      spacing: (6).w,
                      runSpacing: (6).h,
                      children: [
                        if (vehicle.seatingCapacity != null)
                          _buildSpecChip(
                            icon: Icons.event_seat_outlined,
                            label: '${vehicle.seatingCapacity} Seater',
                          ),
                        if (acStatusLabel != null &&
                            acStatusLabel.trim().isNotEmpty)
                          _buildSpecChip(
                            icon: Icons.ac_unit_rounded,
                            label: acStatusLabel.trim(),
                          ),
                        if (vehicle.mfgYear != null)
                          _buildSpecChip(
                            icon: Icons.calendar_today_outlined,
                            label: '${vehicle.mfgYear} Model',
                          ),
                      ],
                    ),
                  ],

                  SizedBox(height: (12).h),
                  const Divider(height: 1, color: cardBorderColor),
                  SizedBox(height: (10).h),

                  // Price per km (when available) + View Details CTA
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: priceText != null && priceText.trim().isNotEmpty
                            ? Text(
                                priceText.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: (15).sp,
                                  fontWeight: FontWeight.w700,
                                  color: tealAccentDark,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      SizedBox(width: (8).w),
                      GestureDetector(
                        key: ValueKey(
                          'catalog_view_details_${vehicle.vehicleId ?? index}',
                        ),
                        behavior: HitTestBehavior.opaque,
                        onTap: openVehicleDetails,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (14).w,
                            vertical: (8).h,
                          ),
                          decoration: BoxDecoration(
                            color: cyanBrand,
                            borderRadius: BorderRadius.circular((20).r),
                            boxShadow: [
                              BoxShadow(
                                color: cyanBrand.withValues(alpha: 0.28),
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
                                  fontSize: (12).sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: (4).w),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: (14).sp,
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
          ],
        ),
      ),
    );
  }

  Widget _buildSpecChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (8).w, vertical: (4).h),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular((8).r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: (13).sp, color: tealAccentDark),
          SizedBox(width: (4).w),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
