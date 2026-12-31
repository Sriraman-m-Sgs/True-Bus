import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/utils/screen_util.dart';

class VehicleDetailsScreen extends StatefulWidget {
  final String? busId;
  final bool isOwnerView;
  final CustomerVehicleModel? vehicle;
  final String? initialTitle;
  final String? initialImage;
  final String? initialRating;
  final String? initialReviews;
  final String? initialPriceText;
  final bool isDemo;
  final String? vehicleCategory;
  final int? seatingCapacity;
  final String? initialDescription;
  final List<String>? initialAmenities;
  final String? initialRegNumber;
  final int? initialMfgYear;
  final String? initialLuggageSpace;
  final String? initialFuelType;
  final String? initialSeatingConfiguration;
  final String? initialSeatingLayout;
  final bool? initialHasAc;
  final String? initialAcFacilityType;
  final String? initialExteriorPhoto;
  final String? initialInteriorPhoto;
  final List<String>? initialAdditionalPhotos;
  final List<String>? initialServiceAreas;
  final List<String>? initialTripTypes;
  final List<String>? initialSuitableFor;

  const VehicleDetailsScreen({
    super.key,
    this.busId,
    this.isOwnerView = false,
    this.vehicle,
    this.initialTitle,
    this.initialImage,
    this.initialRating,
    this.initialReviews,
    this.initialPriceText,
    this.isDemo = false,
    this.vehicleCategory,
    this.seatingCapacity,
    this.initialDescription,
    this.initialAmenities,
    this.initialRegNumber,
    this.initialMfgYear,
    this.initialLuggageSpace,
    this.initialFuelType,
    this.initialSeatingConfiguration,
    this.initialSeatingLayout,
    this.initialHasAc,
    this.initialAcFacilityType,
    this.initialExteriorPhoto,
    this.initialInteriorPhoto,
    this.initialAdditionalPhotos,
    this.initialServiceAreas,
    this.initialTripTypes,
    this.initialSuitableFor,
  });

  @override
  State<VehicleDetailsScreen> createState() => _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends State<VehicleDetailsScreen> {
  static const Color cyanBrand = Color(0xFF00BDD6);
  static const Color cyanBrandDark = Color(0xFF0097A7);
  static const Color greenVerified = Color(0xFF10B981);
  static const Color darkText = Color(0xFF1E2022);
  static const Color bodyText = Color(0xFF475569);
  static const Color mutedText = Color(0xFF718096);
  static const Color cardBorder = Color(0xFFE2E8F0);

  BusDetailData? _remoteDetail;
  CustomerVehicleModel? _remoteVehicle;
  bool _isDetailLoading = false;
  String? _detailError;

  CustomerVehicleModel? get _activeVehicle => _remoteVehicle ?? widget.vehicle;

  String? get _resolvedBackendBusId {
    final explicit = widget.busId?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    final fromVehicle = widget.vehicle?.vehicleId?.trim() ?? '';
    final numeric = int.tryParse(fromVehicle);
    if (numeric != null && numeric > 0) return fromVehicle;
    return null;
  }

  bool get _hasStructuredVehicle => _activeVehicle != null;

  bool get _hasExplicitGallery =>
      _activeVehicle?.hasExplicitGallery == true ||
      widget.initialExteriorPhoto != null ||
      widget.initialInteriorPhoto != null ||
      widget.initialAdditionalPhotos != null;

  bool get _hasStructuredSpecs =>
      _hasStructuredVehicle ||
      widget.initialRegNumber != null ||
      widget.initialMfgYear != null ||
      widget.initialLuggageSpace != null ||
      widget.initialFuelType != null ||
      widget.initialSeatingConfiguration != null ||
      widget.initialSeatingLayout != null ||
      widget.initialHasAc != null ||
      widget.initialAcFacilityType != null;

  bool get _effectiveIsDemo => _activeVehicle?.isDemo ?? widget.isDemo;

  bool get _effectiveIsDocumentsVerified {
    if (_effectiveIsDemo) return false;
    if (_hasStructuredVehicle) {
      return _activeVehicle!.isVerifiedListing ||
          (_remoteDetail != null && _activeVehicle!.isDocumentsVerified);
    }
    return true;
  }

  String get _effectiveTitle {
    final fromModel = _activeVehicle?.vehicleName.trim() ?? '';
    if (fromModel.isNotEmpty) return fromModel;
    final fromInitial = widget.initialTitle?.trim() ?? '';
    if (fromInitial.isNotEmpty) return fromInitial;
    if (_resolvedBackendBusId != null) return 'Vehicle Details';
    return _isTempo ? 'Tempo Traveller' : 'Luxury Tourist Bus';
  }

  String? get _effectiveCategory =>
      _activeVehicle?.category ??
      widget.vehicleCategory ??
      _activeVehicle?.vehicleType;

  String? get _effectiveVehicleType =>
      _activeVehicle?.vehicleType ??
      widget.vehicleCategory ??
      _activeVehicle?.category;

  String? get _effectiveRating {
    final raw = (_activeVehicle?.rating ?? widget.initialRating)?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  String? get _effectiveReviews =>
      _activeVehicle?.reviews ?? widget.initialReviews;

  String? get _effectivePriceText =>
      _remoteVehicle?.priceText ??
      widget.initialPriceText ??
      widget.vehicle?.priceText;

  String? get _effectiveDescription {
    final candidates = <String?>[
      _remoteVehicle?.description,
      widget.initialDescription,
      widget.vehicle?.description,
    ];
    for (final candidate in candidates) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
    }
    return null;
  }

  int? get _effectiveSeatingCapacity =>
      _remoteVehicle?.seatingCapacity ??
      widget.seatingCapacity ??
      widget.vehicle?.seatingCapacity;

  int? get _effectiveMfgYear =>
      _remoteVehicle?.mfgYear ??
      widget.initialMfgYear ??
      widget.vehicle?.mfgYear;

  String? get _effectiveLuggageSpace =>
      _remoteVehicle?.luggageSpace ??
      widget.initialLuggageSpace ??
      widget.vehicle?.luggageSpace;

  String? get _effectiveFuelType =>
      _remoteVehicle?.fuelType ??
      widget.initialFuelType ??
      widget.vehicle?.fuelType;

  String? get _effectiveSeatingConfiguration =>
      _remoteVehicle?.seatingConfiguration ??
      widget.initialSeatingConfiguration ??
      widget.vehicle?.seatingConfiguration;

  String? get _effectiveSeatingLayout =>
      _remoteVehicle?.seatingLayout ??
      widget.initialSeatingLayout ??
      widget.vehicle?.seatingLayout;

  String? get _effectiveRegNumber =>
      _remoteVehicle?.regNumber ??
      widget.initialRegNumber ??
      widget.vehicle?.regNumber;

  String? get _effectiveAcFacilityType =>
      _remoteVehicle?.acFacilityType ??
      widget.initialAcFacilityType ??
      widget.vehicle?.acFacilityType;

  bool? get _effectiveHasAc =>
      _remoteVehicle?.effectiveHasAc ??
      widget.initialHasAc ??
      widget.vehicle?.effectiveHasAc;

  List<String>? get _effectiveAmenities {
    final List<String>? raw = (_remoteVehicle != null &&
            _remoteVehicle!.hasExplicitAmenities)
        ? _remoteVehicle!.amenities
        : (widget.initialAmenities != null
            ? _dedupeStrings(widget.initialAmenities!)
            : (widget.vehicle != null && widget.vehicle!.hasExplicitAmenities)
                ? widget.vehicle!.amenities
                : null);
    if (raw == null) return null;
    final bool hasLuggageSpec = _effectiveLuggageSpace != null;
    return raw.where((label) {
      final lower = label.trim().toLowerCase();
      if (lower == 'others') return false;
      if (hasLuggageSpec &&
          (lower == 'luggage' || lower == 'luggage space')) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  static String _normalizeAmenityToken(String label) {
    return label.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  static bool _isAcToken(String token) =>
      token == 'ac' || token == 'air conditioned';

  static bool _isTvToken(String token) =>
      token == 'tv' ||
      token == 'led tv' ||
      token == 'smart tv' ||
      token == 'television';

  static bool _isWifiToken(String token) =>
      token == 'wi-fi' ||
      token == 'wifi' ||
      token == 'wi fi' ||
      token == 'wi - fi';

  static bool _isRecliningToken(String token) =>
      token == 'reclining' ||
      token == 'reclining seats' ||
      token == 'pushback seats' ||
      token == 'push back seats';

  bool get _isAcSelectedForDisplay {
    if (widget.initialHasAc == false || _activeVehicle?.hasAc == false) {
      return false;
    }
    final List<String>? rawList = (_remoteVehicle != null &&
            _remoteVehicle!.hasExplicitAmenities)
        ? _remoteVehicle!.amenities
        : (widget.initialAmenities != null
            ? _dedupeStrings(widget.initialAmenities!)
            : (widget.vehicle != null && widget.vehicle!.hasExplicitAmenities)
                ? widget.vehicle!.amenities
                : null);
    if (rawList != null) {
      return rawList.any((item) => _isAcToken(_normalizeAmenityToken(item)));
    }
    return _effectiveHasAc == true;
  }

  List<String>? _resolveTopContainerAmenities() {
    if (!_hasStructuredVehicle && widget.initialAmenities == null) {
      return null;
    }
    final List<String>? rawList = _effectiveAmenities;
    if (rawList == null) return null;

    final Set<String> tokens = rawList
        .map(_normalizeAmenityToken)
        .where((e) => e.isNotEmpty)
        .toSet();

    final List<String> selectedTop = <String>[];
    if (_isAcSelectedForDisplay) {
      selectedTop.add('AC');
    }
    if (tokens.any(_isTvToken)) {
      selectedTop.add('TV');
    }
    if (tokens.any(_isWifiToken)) {
      selectedTop.add('Wi-Fi');
    }
    if (tokens.any(_isRecliningToken)) {
      selectedTop.add('Reclining');
    }
    return selectedTop;
  }

  List<String>? get _effectiveServiceAreas {
    if (_remoteVehicle != null) {
      return _remoteVehicle!.serviceAreas;
    }
    if (widget.initialServiceAreas != null) {
      return _dedupeStrings(widget.initialServiceAreas!);
    }
    if (widget.vehicle != null) {
      return widget.vehicle!.serviceAreas;
    }
    return null;
  }

  List<String>? get _effectiveTripTypes {
    if (_remoteVehicle != null) {
      return _remoteVehicle!.tripTypes;
    }
    if (widget.initialTripTypes != null) {
      return _dedupeStrings(widget.initialTripTypes!);
    }
    if (widget.vehicle != null) {
      return widget.vehicle!.tripTypes;
    }
    return null;
  }

  List<String>? get _effectiveSuitableFor {
    if (_remoteVehicle != null) {
      return _remoteVehicle!.suitableFor;
    }
    if (widget.initialSuitableFor != null) {
      return _dedupeStrings(widget.initialSuitableFor!);
    }
    if (widget.vehicle != null) {
      return widget.vehicle!.suitableFor;
    }
    return null;
  }

  String get _rawTitleLower {
    final fromModel = _activeVehicle?.vehicleName.trim() ?? '';
    if (fromModel.isNotEmpty) return fromModel.toLowerCase();
    return (widget.initialTitle?.trim() ?? '').toLowerCase();
  }

  bool get _isUrbania {
    final category = (_effectiveCategory ?? '').toLowerCase();
    final title = _rawTitleLower;
    return category == 'urbania' || title.contains('urbania');
  }

  bool get _isVan {
    final category = (_effectiveCategory ?? '').toLowerCase();
    final title = _rawTitleLower;
    if (category == 'van' || category == 'coach van') return true;
    return title.contains('van') &&
        !title.contains('tempo') &&
        !title.contains('traveller');
  }

  bool get _isTempo {
    if (_isUrbania || _isVan) return false;
    final category = (_effectiveCategory ?? '').toLowerCase();
    if (category == 'tempo traveller' || category == 'traveler') return true;
    final title = _rawTitleLower;
    final img = (widget.initialImage ?? _activeVehicle?.primaryPhoto ?? '')
        .toLowerCase();
    return title.contains('tempo') ||
        title.contains('traveller') ||
        img.contains('traveler') ||
        img.contains('tembo');
  }

  List<String> get _legacyGalleryImages {
    if (_isUrbania || _isVan) {
      return const [
        'Assets/traveller_module/home_assets/topexample_bus_image_4.png',
        'Assets/traveller_module/home_assets/tembo_image_1.png',
        'Assets/traveller_module/home_assets/tembo_image_2.png',
        'Assets/traveller_module/home_assets/tembo_image_3.png',
      ];
    }
    return _isTempo
        ? const [
            'Assets/traveller_module/home_assets/tembo_image_2.png',
            'Assets/traveller_module/home_assets/tembo_image_3.png',
            'Assets/traveller_module/home_assets/tembo_image_4.png',
            'Assets/traveller_module/home_assets/tembo_image_5.png',
          ]
        : const [
            'Assets/traveller_module/images/bus_example_1.png',
            'Assets/traveller_module/images/bus_example_3.png',
            'Assets/traveller_module/images/bus_example_4.png',
            'Assets/traveller_module/images/bus_example_2.png',
          ];
  }

  /// Resolved gallery images in canonical order (Exterior, Interior, Additional)
  /// when vehicle/gallery data is supplied, or legacy stock images otherwise.
  List<String> get _galleryImages {
    if (_hasExplicitGallery) {
      final raw = <String>[
        if ((_remoteVehicle?.exteriorPhoto ??
                    widget.initialExteriorPhoto ??
                    widget.vehicle?.exteriorPhoto)
                ?.trim()
                .isNotEmpty ==
            true)
          (_remoteVehicle?.exteriorPhoto ??
                  widget.initialExteriorPhoto ??
                  widget.vehicle?.exteriorPhoto)!
              .trim()
        else if (widget.initialImage?.trim().isNotEmpty == true)
          widget.initialImage!.trim(),
        if ((_remoteVehicle?.interiorPhoto ??
                    widget.initialInteriorPhoto ??
                    widget.vehicle?.interiorPhoto)
                ?.trim()
                .isNotEmpty ==
            true)
          (_remoteVehicle?.interiorPhoto ??
                  widget.initialInteriorPhoto ??
                  widget.vehicle?.interiorPhoto)!
              .trim(),
        ...(_remoteVehicle?.additionalPhotos ??
                widget.initialAdditionalPhotos ??
                widget.vehicle?.additionalPhotos ??
                const <String>[])
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty),
      ];
      return _dedupeStrings(raw);
    }
    if (_hasStructuredVehicle) {
      return _activeVehicle!.allPhotos;
    }
    if (_resolvedBackendBusId != null) {
      return const <String>[];
    }
    return _legacyGalleryImages;
  }

  static List<String> _dedupeStrings(Iterable<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in values) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return result;
  }

  late int _selectedImageIndex;

  @override
  void initState() {
    super.initState();
    _selectedImageIndex = -1; // Default to main primary photo
    if (!_hasStructuredVehicle &&
        !_hasExplicitGallery &&
        widget.initialImage != null) {
      final index = _galleryImages.indexOf(widget.initialImage!);
      if (index != -1) {
        _selectedImageIndex = index;
      }
    }
    if (!widget.isOwnerView) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          context.read<WishlistProvider>().ensureWishlistIdsLoaded();
        } catch (_) {}
      });
    }
    if (_resolvedBackendBusId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadRemoteBusDetails();
      });
    }
  }

  Future<void> _loadRemoteBusDetails() async {
    final targetBusId = _resolvedBackendBusId;
    if (targetBusId == null) return;

    setState(() {
      _isDetailLoading = true;
      _detailError = null;
    });

    try {
      // Ensure API 2508 labels are available so amenity/category/status IDs map cleanly.
      if (widget.isOwnerView) {
        try {
          await context.read<OwnerVehicleListingProvider>().loadDropdownMasterList();
        } catch (_) {}
      }
      final response = await BusApiService.fetchBusDetails(targetBusId);
      if (!mounted) return;

      if (response.error || response.data == null) {
        setState(() {
          _isDetailLoading = false;
          _detailError = response.errorMsg.isNotEmpty
              ? response.errorMsg
              : 'Unable to load bus details.';
        });
        return;
      }

      setState(() {
        _remoteDetail = response.data;
        _remoteVehicle = response.data!.toCustomerVehicleModel();
        _isDetailLoading = false;
        _detailError = null;
        if (_selectedImageIndex >= _galleryImages.length) {
          _selectedImageIndex = -1;
        }
      });
    } on BusApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        _detailError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDetailLoading = false;
        _detailError = 'Unable to load bus details right now. Please try again.';
      });
    }
  }

  Future<void> _handleOwnerEditPressed() async {
    final provider = context.read<OwnerVehicleListingProvider>();
    final messenger = ScaffoldMessenger.of(context);
    BusDetailData? detail = _remoteDetail;
    if (detail == null) {
      final busId = _resolvedBackendBusId;
      if (busId == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Valid backend bus ID is unavailable for editing.'),
            backgroundColor: Color(0xFFEF4444),
          ),
        );
        return;
      }
      await provider.loadDropdownMasterList();
      detail = await provider.fetchBusDetails(busId);
      if (!mounted) return;
      if (detail == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              provider.busDetailError ?? 'Unable to load bus details for editing.',
            ),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
        return;
      }
    } else {
      await provider.loadDropdownMasterList();
    }

    provider.loadBusDetailForEdit(detail);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ListVehicleScreen(),
      ),
    );
    if (!mounted) return;
    await _loadRemoteBusDetails();
  }

  @override
  void didUpdateWidget(covariant VehicleDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.vehicle != oldWidget.vehicle ||
        widget.initialExteriorPhoto != oldWidget.initialExteriorPhoto ||
        widget.initialInteriorPhoto != oldWidget.initialInteriorPhoto ||
        widget.initialAdditionalPhotos != oldWidget.initialAdditionalPhotos ||
        widget.initialImage != oldWidget.initialImage ||
        _selectedImageIndex >= _galleryImages.length) {
      _selectedImageIndex = -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Header (back arrow + Vehicle Details title) - pinned at top, does not scroll
            _buildTopHeader(),

            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(bottom: (8).h),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: ScreenUtil.isTablet ? 720.0 : double.infinity,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    // 1. Featured Vehicle Image Carousel with Overlays (Full Width)
                    _buildFeaturedImageSection(),

                    if (_isDetailLoading)
                      Container(
                        key: const ValueKey('bus_detail_loading_banner'),
                        width: double.infinity,
                        margin: EdgeInsets.fromLTRB(
                          (16).w,
                          (12).h,
                          (16).w,
                          0,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: (12).w,
                          vertical: (8).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular((10).r),
                          border: Border.all(color: const Color(0xFFCCFBF1)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.sync_rounded,
                              size: (16).sp,
                              color: cyanBrandDark,
                            ),
                            SizedBox(width: (8).w),
                            Expanded(
                              child: Text(
                                'Loading latest bus details...',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: darkText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (_detailError != null)
                      Container(
                        key: const ValueKey('bus_detail_error_banner'),
                        width: double.infinity,
                        margin: EdgeInsets.fromLTRB(
                          (16).w,
                          (12).h,
                          (16).w,
                          0,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: (12).w,
                          vertical: (8).h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular((10).r),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: (16).sp,
                              color: const Color(0xFFEF4444),
                            ),
                            SizedBox(width: (8).w),
                            Expanded(
                              child: Text(
                                _detailError!,
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  color: const Color(0xFF991B1B),
                                ),
                              ),
                            ),
                            TextButton(
                              key: const ValueKey('bus_detail_retry_button'),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: (8).w,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: _loadRemoteBusDetails,
                              child: Text(
                                'Retry',
                                style: GoogleFonts.poppins(
                                  fontSize: (11).sp,
                                  fontWeight: FontWeight.w700,
                                  color: cyanBrandDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_resolvedBackendBusId != null && _activeVehicle == null)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: (16).w,
                          vertical: (20).h,
                        ),
                        child: _isDetailLoading
                            ? Center(
                                key: const ValueKey('bus_detail_loading_state'),
                                child: Text(
                                  'Loading vehicle details...',
                                  style: GoogleFonts.poppins(
                                    fontSize: (13).sp,
                                    fontWeight: FontWeight.w500,
                                    color: darkText,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      )
                    else
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: (16).w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if ((!_hasStructuredVehicle && !_hasExplicitGallery && _resolvedBackendBusId == null) ||
                              _galleryImages.length > 1) ...[
                            SizedBox(height: (16).h),

                            // 2. Thumbnail Gallery Row
                            _buildGalleryThumbnails(),
                          ],

                          SizedBox(height: (20).h),

                          // 2b. Per Km Rate Badge & Animated GIF
                          _buildRateAndGifRow(),

                          SizedBox(height: (18).h),

                          // 3. Vehicle Overview Card (Title, Rating, Badges)
                          _buildOverviewCard(),

                          SizedBox(height: (24).h),

                          // 4. Quick Specs Tri-Card (Seater, Type, Year)
                          _buildQuickSpecsRow(),

                          SizedBox(height: (26).h),

                          // 5. Bus Information Section
                          _buildBusInfoSection(),

                          SizedBox(height: (26).h),

                          // 6. Amenities Section
                          _buildAmenitiesSection(),

                          SizedBox(height: (26).h),

                          // 8. Verification & Documents Section (matching Figma Image 2)
                          _buildDocumentsSection(),

                          if (_remoteDetail != null) ...[
                            SizedBox(height: (24).h),
                            _buildBookedDatesSection(_remoteDetail!),
                          ],
                        ],
                      ),
                    ),

                    SizedBox(height: (30).h),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 12. Bottom Sticky "Book Now" Button (no animation)
            _buildBottomActionBar(),
          ],
        ),
      ),
    );
  }

  /// Top Header Bar (Back button + "Vehicle Details" text) that scrolls with the content
  Widget _buildTopHeader() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              padding: EdgeInsets.all((6).w),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_back,
                color: darkText,
                size: (26).sp,
              ),
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: Text(
              'Vehicle Details',
              style: GoogleFonts.poppins(
                color: darkText,
                fontSize: (19.5).sp,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// 1. Featured Hero Image with Overlays
  Widget _buildFeaturedImageSection() {
    final String? fallbackHero =
        (_hasStructuredVehicle ||
                _hasExplicitGallery ||
                _resolvedBackendBusId != null)
            ? (_galleryImages.isNotEmpty
                ? _galleryImages.first
                : widget.initialImage)
            : (widget.initialImage ??
                (_isTempo
                    ? 'Assets/traveller_module/home_assets/traveler_example_image_1.png'
                    : 'Assets/traveller_module/home_assets/bus_example_image_1.png'));
    final String? currentImage = (_selectedImageIndex >= 0 &&
            _selectedImageIndex < _galleryImages.length)
        ? _galleryImages[_selectedImageIndex]
        : fallbackHero;

    return Stack(
      children: [
        // Full-width Main Image Container
        AspectRatio(
          aspectRatio: 16 / 9,
          child: (currentImage != null && currentImage.trim().isNotEmpty)
              ? CustomerVehicleModel.buildPhotoWidget(
                  currentImage,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: () => _buildHeroFallback(),
                )
              : _buildHeroFallback(
                  message: 'No vehicle photos available',
                ),
        ),

        // Verified / Demo / Pending Pill (Top-Left)
        Positioned(
          top: (12).h,
          left: (12).w,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (5).h),
            decoration: BoxDecoration(
              color: _effectiveIsDemo || !_effectiveIsDocumentsVerified
                  ? const Color(0xFFF1F5F9)
                  : const Color(0xFFD7F2F4),
              borderRadius: BorderRadius.circular((20).r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: (6).r,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_effectiveIsDemo || !_effectiveIsDocumentsVerified)
                  Icon(
                    _effectiveIsDemo
                        ? Icons.info_outline_rounded
                        : Icons.hourglass_top_rounded,
                    size: (15).sp,
                    color: const Color(0xFF475569),
                  )
                else
                  Image.asset(
                    'Assets/traveller_module/images/Verified.png',
                    width: (15).w,
                    height: (15).w,
                    fit: BoxFit.contain,
                  ),
                SizedBox(width: (6).w),
                Text(
                  _effectiveIsDemo
                      ? 'Demo Preview'
                      : (_effectiveIsDocumentsVerified
                          ? 'Verified'
                          : 'Verification Pending'),
                  style: GoogleFonts.poppins(
                    fontSize: (12.5).sp,
                    fontWeight: FontWeight.w700,
                    color: _effectiveIsDemo || !_effectiveIsDocumentsVerified
                        ? const Color(0xFF475569)
                        : const Color(0xFF006E3E),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Floating Action Buttons (Top-Right: Favorite & Share)
        Positioned(
          top: (12).h,
          right: (12).w,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Heart / Favorite Button (Customer view only)
              if (!widget.isOwnerView)
              Consumer<WishlistProvider>(
                builder: (context, wishlistProvider, _) {
                  final String title = _effectiveTitle;
                  final String imageAsset = fallbackHero ?? '';
                  final String rating = _effectiveRating ?? '';
                  final String? resolvedBusId =
                      _activeVehicle?.vehicleId ?? _resolvedBackendBusId;
                  final bool isFav = wishlistProvider.isVehicleWishlisted(
                    vehicleId: resolvedBusId,
                    title: title,
                    imageAsset: imageAsset,
                  );
                  final bool isInFlight = wishlistProvider
                      .isBusOperationInProgress(resolvedBusId);

                  return GestureDetector(
                    key: ValueKey('details_vehicle_heart_${resolvedBusId ?? title}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: isInFlight
                        ? () {}
                        : () => handleWishlistHeartTap(
                              context,
                              WishlistItem(
                                vehicleId: resolvedBusId,
                                title: title,
                                imageAsset: imageAsset,
                                rating: rating,
                                subtitle:
                                    CustomerVehicleModel.resolveDisplayDescription(
                                  _effectiveDescription,
                                ),
                                vehicle: _activeVehicle,
                              ),
                            ),
                    child: Container(
                      width: (28).w,
                      height: (28).w,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: (6).r,
                            offset: Offset(0, (2).h),
                          ),
                        ],
                      ),
                      child: Center(
                        child: isInFlight
                            ? SizedBox(
                                width: (13).sp,
                                height: (13).sp,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFC9DE29),
                                ),
                              )
                            : isFav
                            ? Icon(
                                Icons.favorite_rounded,
                                size: (17).sp,
                                color: const Color(0xFFC9DE29),
                              )
                            : Image.asset(
                                'Assets/traveller_module/home_assets/hear_icon_2.png',
                                width: (17).w,
                                height: (17).w,
                                fit: BoxFit.contain,
                                alignment: Alignment.center,
                                errorBuilder: (_, error, stackTrace) =>
                                    Icon(
                                  Icons.favorite_border_rounded,
                                  size: (17).sp,
                                  color: const Color(0xFFC9DE29),
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),

              SizedBox(width: (8).w),

              // Share Button (Increased icon size, reduced white background size)
              GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Vehicle details link copied!',
                        style: GoogleFonts.poppins(),
                      ),
                      backgroundColor: cyanBrand,
                    ),
                  );
                },
                child: Container(
                  width: (27).w,
                  height: (27).w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: (6).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      'Assets/traveller_module/images/share_icon_2.png',
                      width: (27).w,
                      height: (27).w,
                      fit: BoxFit.contain,
                      errorBuilder: (_, error, stackTrace) => Icon(
                        Icons.share_outlined,
                        size: (16).sp,
                        color: cyanBrandDark,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Reset to first main image pill when viewing a thumbnail image
        if (_selectedImageIndex != -1)
          Positioned(
            bottom: (10).h,
            right: (10).w,
            child: GestureDetector(
              onTap: () => setState(() => _selectedImageIndex = -1),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: (9).w,
                  vertical: (4).h,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular((16).r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: (6).r,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_back_rounded,
                      size: (14).sp,
                      color: darkText,
                    ),
                    SizedBox(width: (4).w),
                    Text(
                      'Main Image',
                      style: GoogleFonts.poppins(
                        fontSize: (11).sp,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeroFallback({String? message}) {
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isTempo
                  ? Icons.airport_shuttle_rounded
                  : Icons.directions_bus_rounded,
              color: cyanBrand,
              size: 48,
            ),
            if (message != null) ...[
              SizedBox(height: (6).h),
              Text(
                message,
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w500,
                  color: mutedText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 2. Thumbnail Gallery Row
  Widget _buildGalleryThumbnails() {
    if (_galleryImages.length <= 1 &&
        (_hasStructuredVehicle || _hasExplicitGallery)) {
      return const SizedBox.shrink();
    }
    if (_galleryImages.length > 4) {
      return SizedBox(
        height: (64).h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _galleryImages.length,
          separatorBuilder: (_, _) => SizedBox(width: (8).w),
          itemBuilder: (context, index) => SizedBox(
            width: (92).w,
            child: _buildThumbnailItem(index),
          ),
        ),
      );
    }
    return Row(
      children: [
        for (int index = 0; index < _galleryImages.length; index++) ...[
          if (index > 0) SizedBox(width: (8).w),
          Expanded(child: _buildThumbnailItem(index)),
        ],
      ],
    );
  }

  Widget _buildThumbnailItem(int index) {
    final bool isSelected = _selectedImageIndex == index;
    return GestureDetector(
      key: ValueKey('customer_details_thumbnail_$index'),
      onTap: () {
        setState(() {
          _selectedImageIndex = isSelected ? -1 : index;
        });
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular((10).r),
          border: Border.all(
            color: isSelected ? cyanBrand : Colors.transparent,
            width: 2.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: cyanBrand.withValues(alpha: 0.3),
                    blurRadius: (6).r,
                    offset: Offset(0, (2).h),
                  ),
                ]
              : [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular((8).r),
          child: AspectRatio(
            aspectRatio: 16 / 11,
            child: CustomerVehicleModel.buildPhotoWidget(
              _galleryImages[index],
              fit: BoxFit.cover,
              errorBuilder: () => Container(
                color: const Color(0xFFF1F5F9),
                child: const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: mutedText,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 2b. Per Km Rate Pill & Animated GIF with Rupee icon and Flipping Speaker
  Widget _buildRateAndGifRow() {
    final String? customPrice = _effectivePriceText;
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFA2E011),
                  Color(0xFF17BDC8),
                ],
              ),
              borderRadius: BorderRadius.circular((20).r),
            ),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: (14).w, vertical: (5).h),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF5CCEDD),
                    Color(0xFFBAEFC0),
                    Color(0xFFCBF05E),
                  ],
                ),
                borderRadius: BorderRadius.circular((18.5).r),
              ),
              child: _effectiveIsDemo
                  ? Text(
                      'Demo Rate (N/A)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (12).sp,
                        fontWeight: FontWeight.w600,
                        color: darkText,
                      ),
                    )
                  : (customPrice != null
                        ? Text(
                            customPrice,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (12.5).sp,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          )
                        : Text(
                            'Rate Not Specified',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: (12).sp,
                              fontWeight: FontWeight.w600,
                              color: darkText,
                            ),
                          )),
            ),
          ),
        ),
        SizedBox(width: (10).w),
        const _FlippingSpeaker(),
      ],
    );
  }

  /// 3. Vehicle Overview Card
  Widget _buildOverviewCard() {
    final String title = _effectiveTitle;
    final String? rating = _effectiveRating;
    final String? regNumber = _effectiveRegNumber;
    final List<String>? overviewAmenities = _resolveTopContainerAmenities();
    final String? descriptionText = widget.isOwnerView
        ? _effectiveDescription
        : CustomerVehicleModel.resolveDisplayDescription(
            _effectiveDescription,
          );

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((14).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
          BoxShadow(
            color: const Color(0xFF00BDD6).withValues(alpha: 0.03),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: (19.5).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),

          if (regNumber != null) ...[
            SizedBox(height: (6).h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (4).h),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular((16).r),
                border: Border.all(color: cardBorder, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.credit_card_outlined,
                    size: (13).sp,
                    color: cyanBrandDark,
                  ),
                  SizedBox(width: (5).w),
                  Text(
                    regNumber,
                    style: GoogleFonts.poppins(
                      fontSize: (11.5).sp,
                      fontWeight: FontWeight.w600,
                      color: darkText,
                    ),
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: (4).h),

          // Rating Row / Demo Notice
          if (_effectiveIsDemo)
            Text(
              'Temporary Demo Preview · Not Verified Inventory',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedText,
                fontWeight: FontWeight.w500,
              ),
            )
          else if (rating != null ||
              (_effectiveReviews != null &&
                  _effectiveReviews!.trim().isNotEmpty))
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (rating != null) ...[
                  Icon(
                    Icons.star_rounded,
                    color: const Color(0xFFFACC15),
                    size: (16).sp,
                  ),
                  SizedBox(width: (4).w),
                  Text(
                    rating,
                    style: GoogleFonts.poppins(
                      fontSize: (13.5).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                ],
                if (_effectiveReviews != null &&
                    _effectiveReviews!.trim().isNotEmpty) ...[
                  SizedBox(width: (6).w),
                  Flexible(
                    child: Text(
                      _effectiveReviews!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: (12.5).sp,
                        color: mutedText,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ],
            )
          else
            Text(
              'No ratings yet',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),

          if (descriptionText != null) ...[
            SizedBox(height: (8).h),
            Text(
              descriptionText,
              key: const ValueKey('vehicle_details_description_text'),
              style: GoogleFonts.poppins(
                fontSize: (13).sp,
                color: bodyText,
                height: 1.4,
              ),
            ),
          ],

          if (overviewAmenities != null && overviewAmenities.isNotEmpty) ...[
            SizedBox(height: (14).h),
            Wrap(
              key: const ValueKey('customer_top_amenities_wrap'),
              spacing: (6).w,
              runSpacing: (8).h,
              children: overviewAmenities
                  .map((amenity) {
                    final visual = _amenityVisualFor(amenity);
                    return _buildFeaturePill(
                      visual.assetPath,
                      amenity,
                      fallbackIcon: visual.fallbackIcon,
                    );
                  })
                  .toList(growable: false),
            ),
          ] else if (overviewAmenities == null && !_hasStructuredVehicle) ...[
            SizedBox(height: (14).h),
            // Legacy 2x2 Feature Tags
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: _buildFeaturePill(
                    'Assets/traveller_module/images/ac_icon_2.png',
                    'Air Conditioned',
                  ),
                ),
                SizedBox(width: (4).w),
                Expanded(
                  child: _buildFeaturePill(
                    'Assets/traveller_module/images/lagage_icon_2.png',
                    'Luggage Space',
                  ),
                ),
              ],
            ),
            SizedBox(height: (8).h),
            Row(
              children: [
                Expanded(
                  child: _buildFeaturePill(
                    'Assets/traveller_module/images/charging_icon_1.png',
                    'Charging',
                  ),
                ),
                SizedBox(width: (4).w),
                Expanded(
                  child: _buildFeaturePill(
                    'Assets/traveller_module/images/wifi_icon_1.png',
                    'Wi-Fi(On Request)',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Feature Pill Tag
  Widget _buildFeaturePill(
    String? iconAsset,
    String text, {
    IconData fallbackIcon = Icons.check_circle_outline,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (6).w, vertical: (6.5).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          if (iconAsset != null)
            Image.asset(
              iconAsset,
              width: (15).w,
              height: (15).w,
              fit: BoxFit.contain,
              errorBuilder: (_, error, stackTrace) => Icon(
                fallbackIcon,
                size: 14,
                color: cyanBrandDark,
              ),
            )
          else
            Icon(
              fallbackIcon,
              size: 14,
              color: cyanBrandDark,
            ),
          SizedBox(width: (6).w),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w500,
                color: darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Quick Specs Tri-Card (Seater, Type, Year)
  Widget _buildQuickSpecsRow() {
    final int? seats = _effectiveSeatingCapacity;
    final String seatsValue = seats != null
        ? '$seats Seater'
        : (_hasStructuredSpecs
              ? 'Not specified'
              : (_isTempo ? '30 Seater' : '49 Seater'));
    final String typeValue = _hasStructuredSpecs
        ? (_effectiveVehicleType ?? 'Not specified')
        : (_isUrbania
              ? 'Urbania'
              : (_isVan ? 'Van' : (_isTempo ? 'Tempo' : 'Tourist Bus')));
    final int? year = _effectiveMfgYear;
    final String yearValue = year != null
        ? '$year Model'
        : (_effectiveIsDemo
              ? 'Demo'
              : (_hasStructuredSpecs ? 'Not specified' : '2023 Model'));

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildSpecCard(
              iconAsset: 'Assets/traveller_module/images/seat_icon_3.png',
              fallbackIcon: Icons.airline_seat_recline_normal_rounded,
              value: seatsValue,
              label: 'Seating Capacity',
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: _buildSpecCard(
              iconAsset: (_isTempo || _isVan || _isUrbania)
                  ? 'Assets/traveller_module/images/cartrain_icon_1.png'
                  : 'Assets/traveller_module/images/bus_icon_1.png',
              fallbackIcon: (_isTempo || _isVan || _isUrbania)
                  ? Icons.airport_shuttle_rounded
                  : Icons.directions_bus_outlined,
              value: typeValue,
              label: 'Vehicle Type',
            ),
          ),
          SizedBox(width: (8).w),
          Expanded(
            child: _buildSpecCard(
              iconAsset: 'Assets/traveller_module/images/date_icon_2.png',
              fallbackIcon: Icons.calendar_today_outlined,
              value: yearValue,
              label: 'Vehicle Year',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecCard({
    required String iconAsset,
    required IconData fallbackIcon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: (10).h, horizontal: (6).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (8).r,
            spreadRadius: (1).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: (34).w,
            height: (34).w,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F9F7),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Image.asset(
                iconAsset,
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => Icon(
                  fallbackIcon,
                  size: 18,
                  color: cyanBrandDark,
                ),
              ),
            ),
          ),
          SizedBox(height: (6).h),
          Text(
            value,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (2).h),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: (10.5).sp,
              color: mutedText,
            ),
          ),
        ],
      ),
    );
  }

  /// 5. Bus / Tempo Information Section
  Widget _buildBusInfoSection() {
    final List<String>? serviceAreas = _effectiveServiceAreas;
    final List<String>? tripTypes = _effectiveTripTypes;
    final List<String>? suitableFor = _effectiveSuitableFor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: (18).sp,
              color: cyanBrandDark,
            ),
            SizedBox(width: (7).w),
            Expanded(
              child: Text(
                _isUrbania
                    ? 'Urbania Information'
                    : (_isVan
                          ? 'Van Information'
                          : (_isTempo ? 'Tempo Information' : 'Bus Information')),
                style: GoogleFonts.poppins(
                  fontSize: (14).sp,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: (10).h),

        if (_hasStructuredSpecs)
          ..._buildDynamicSpecRows()
        else ...[
          // Legacy 2x2 Specs Grid with solid #F2F8FD background
          Row(
            children: [
              Expanded(
                child: _buildInfoGridTile(
                  label: 'AC Facility',
                  valueWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.all((2.5).w),
                        decoration: const BoxDecoration(
                          color: Color(0xFFD7F2F4),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: (11).sp,
                          color: const Color(0xFF007D56),
                        ),
                      ),
                      SizedBox(width: (5).w),
                      Flexible(
                        child: Text(
                          _isTempo ? 'Yes (Dual)' : '(Dual Chiller)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w700,
                            color: darkText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  backgroundColor: const Color(0xFFF2F8FD),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: _buildInfoGridTile(
                  label: _isTempo ? 'Configuration' : 'Sleeper / Seater',
                  value: _isTempo ? 'Seater Only' : 'No (Seater Coach)',
                  backgroundColor: const Color(0xFFF2F8FD),
                ),
              ),
            ],
          ),
          SizedBox(height: (8).h),
          Row(
            children: [
              Expanded(
                child: _buildInfoGridTile(
                  label: 'Seating Layout',
                  value: _isTempo ? '1 + 1 Executive' : '2 + 2 Pushback',
                  backgroundColor: const Color(0xFFF2F8FD),
                ),
              ),
              SizedBox(width: (8).w),
              Expanded(
                child: _buildInfoGridTile(
                  label: 'Fuel Type',
                  value: _effectiveIsDemo ? 'Not Specified (Demo)' : 'Diesel',
                  backgroundColor: const Color(0xFFF2F8FD),
                ),
              ),
            ],
          ),
        ],

        if (serviceAreas != null) ...[
          SizedBox(height: (16).h),
          Text(
            'Service Areas',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (8).h),
          if (serviceAreas.isEmpty)
            Text(
              'Not specified',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: mutedText,
              ),
            )
          else
            Wrap(
              spacing: (8).w,
              runSpacing: (8).h,
              children: serviceAreas
                  .map(
                    (area) => _buildMetadataPill(
                      icon: Icons.location_on_outlined,
                      label: area,
                    ),
                  )
                  .toList(growable: false),
            ),
        ],

        if (tripTypes != null) ...[
          SizedBox(height: (16).h),
          Text(
            'Suitable For',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (8).h),
          if (tripTypes.isEmpty)
            Text(
              'Not specified',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: mutedText,
              ),
            )
          else
            Wrap(
              spacing: (8).w,
              runSpacing: (8).h,
              children: tripTypes
                  .map(
                    (trip) => _buildMetadataPill(
                      icon: Icons.route_outlined,
                      label: trip,
                    ),
                  )
                  .toList(growable: false),
            ),
        ],

        if (suitableFor != null && suitableFor.isNotEmpty) ...[
          SizedBox(height: (16).h),
          Text(
            'Suitable For',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (10).h),
          Wrap(
            spacing: (10).w,
            runSpacing: (8).h,
            children: suitableFor
                .map(
                  (label) => _buildMetadataPill(
                    icon: Icons.check_circle_outline,
                    label: label,
                  ),
                )
                .toList(growable: false),
          ),
        ] else if (!_hasStructuredSpecs) ...[
          SizedBox(height: (16).h),
          // Suitable For Section (legacy static vehicles)
          Text(
            'Suitable For',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (10).h),
          Wrap(
            spacing: (10).w,
            runSpacing: (8).h,
            children: [
              _buildSuitablePill(
                'Assets/traveller_module/home_assets/family_icon_1.png',
                'Family Trips',
              ),
              _buildSuitablePill(
                _isTempo
                    ? 'Assets/traveller_module/home_assets/group_icon_1.png'
                    : 'Assets/traveller_module/images/building_icon_1.png',
                'Corporate Tours',
              ),
              _buildSuitablePill(
                'Assets/traveller_module/home_assets/temple_icon_1.png',
                'Temple Tours',
              ),
              _buildSuitablePill(
                'Assets/traveller_module/images/education_icon_1.png',
                'College Trips',
              ),
            ],
          ),
        ],
      ],
    );
  }

  List<Widget> _buildDynamicSpecRows() {
    final List<Widget> tiles = <Widget>[];
    final String? acType = _effectiveAcFacilityType?.trim();

    if (_isAcSelectedForDisplay &&
        acType != null &&
        acType.isNotEmpty &&
        acType.toLowerCase() != 'not specified' &&
        acType.toLowerCase() != 'other') {
      tiles.add(
        _buildInfoGridTile(
          label: 'AC Facility Type',
          value: acType,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    if (_effectiveSeatingConfiguration != null) {
      tiles.add(
        _buildInfoGridTile(
          label: 'Configuration',
          value: _effectiveSeatingConfiguration!,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    if (_effectiveSeatingLayout != null) {
      tiles.add(
        _buildInfoGridTile(
          label: 'Seating Layout',
          value: _effectiveSeatingLayout!,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    final String? fuelDisplay = _effectiveFuelType ??
        (_effectiveIsDemo ? 'Not Specified (Demo)' : null);
    if (fuelDisplay != null) {
      tiles.add(
        _buildInfoGridTile(
          label: 'Fuel Type',
          value: fuelDisplay,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    if (_effectiveLuggageSpace != null) {
      tiles.add(
        _buildInfoGridTile(
          label: 'Luggage Space',
          value: _effectiveLuggageSpace!,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    if (_effectiveRegNumber != null) {
      tiles.add(
        _buildInfoGridTile(
          label: 'Registration Number',
          value: _effectiveRegNumber!,
          backgroundColor: const Color(0xFFF2F8FD),
        ),
      );
    }

    if (tiles.isEmpty) {
      return [
        Text(
          'Vehicle specifications not provided',
          style: GoogleFonts.poppins(
            fontSize: (12.5).sp,
            color: mutedText,
          ),
        ),
      ];
    }

    final rows = <Widget>[];
    for (int i = 0; i < tiles.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: (8).h));
      final Widget first = tiles[i];
      final Widget? second = i + 1 < tiles.length ? tiles[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              SizedBox(width: (8).w),
              Expanded(child: second ?? const SizedBox.shrink()),
            ],
          ),
        ),
      );
    }
    return rows;
  }

  Widget _buildMetadataPill({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (7.5).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: (15).sp,
            color: const Color(0xFF00A88F),
          ),
          SizedBox(width: (6).w),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: (11.5).sp,
                fontWeight: FontWeight.w500,
                color: darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoGridTile({
    required String label,
    String? value,
    Widget? valueWidget,
    bool isAccent = false,
    Widget? leading,
    Color? backgroundColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (10).h),
      decoration: BoxDecoration(
        color: backgroundColor ?? const Color(0xFFF2F8FD),
        borderRadius: BorderRadius.circular((12).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: (4).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          if (leading != null) ...[
            leading,
            SizedBox(width: (6).w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: (11).sp,
                    color: mutedText,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: (3).h),
                if (valueWidget != null)
                  valueWidget
                else
                  Text(
                    value ?? '',
                    style: GoogleFonts.poppins(
                      fontSize: (12.5).sp,
                      fontWeight: FontWeight.w700,
                      color: isAccent ? greenVerified : darkText,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuitablePill(String iconAsset, String label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: (12).w, vertical: (7.5).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((20).r),
        border: Border.all(color: cardBorder, width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Image.asset(
            iconAsset,
            width: (15).w,
            height: (15).w,
            fit: BoxFit.contain,
            color: const Color(0xFF00A88F),
            errorBuilder: (_, error, stackTrace) => const Icon(
              Icons.check_circle_outline,
              size: 15,
              color: Color(0xFF00A88F),
            ),
          ),
          SizedBox(width: (6).w),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: (11.5).sp,
              fontWeight: FontWeight.w500,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  /// 6. Amenities Section
  Widget _buildAmenitiesSection() {
    final List<String>? filteredExplicit = _effectiveAmenities;
    final List<Map<String, dynamic>> amenities = filteredExplicit != null
        ? filteredExplicit
            .map((label) {
              final visual = _amenityVisualFor(label);
              return <String, dynamic>{
                'icon': visual.assetPath,
                'fallbackIcon': visual.fallbackIcon,
                'label': label,
              };
            })
            .toList(growable: false)
        : const <Map<String, dynamic>>[
            {
              'icon': 'Assets/traveller_module/images/charging_icon_1.png',
              'fallbackIcon': Icons.bolt_rounded,
              'label': 'Charging',
            },
            {
              'icon': 'Assets/traveller_module/home_assets/music_icon_1.png',
              'fallbackIcon': Icons.music_note_rounded,
              'label': 'Music',
            },
            {
              'icon': 'Assets/traveller_module/images/tv_icon_1.png',
              'fallbackIcon': Icons.tv_rounded,
              'label': 'TV',
            },
            {
              'icon': 'Assets/traveller_module/images/wifi_icon_1.png',
              'fallbackIcon': Icons.wifi_rounded,
              'label': 'Wi-Fi',
            },
            {
              'icon': 'Assets/traveller_module/images/firstaid_icon_1.png',
              'fallbackIcon': Icons.medical_services_outlined,
              'label': 'First Aid Box',
            },
            {
              'icon': 'Assets/traveller_module/images/fireexit_icon_1.png',
              'fallbackIcon': Icons.fire_extinguisher_outlined,
              'label': 'Fire Extinguisher',
            },
          ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Amenities',
            style: GoogleFonts.poppins(
              fontSize: (14).sp,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
          SizedBox(height: (10).h),
          if (amenities.isEmpty)
            Text(
              'No amenities listed',
              style: GoogleFonts.poppins(
                fontSize: (12.5).sp,
                color: mutedText,
              ),
            )
          else
            GridView.builder(
              key: const ValueKey('customer_full_amenities_grid'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: amenities.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 1.25,
                crossAxisSpacing: (8).w,
                mainAxisSpacing: (8).h,
              ),
              itemBuilder: (context, index) {
                final item = amenities[index];
                final String? iconAsset = item['icon'] as String?;
                final IconData fallbackIcon =
                    (item['fallbackIcon'] as IconData?) ??
                        Icons.check_circle_outline;
                final String label = item['label'] as String;

                return Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (4).w,
                    vertical: (6).h,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FDFE),
                    borderRadius: BorderRadius.circular((10).r),
                    border: Border.all(
                      color: const Color(0xFFB2EBF2),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: (5).r,
                        offset: Offset(0, (2).h),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (iconAsset != null)
                        Image.asset(
                          iconAsset,
                          width: (18).w,
                          height: (18).w,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stackTrace) => Icon(
                            fallbackIcon,
                            size: 18,
                            color: cyanBrandDark,
                          ),
                        )
                      else
                        Icon(
                          fallbackIcon,
                          size: 18,
                          color: cyanBrandDark,
                        ),
                      SizedBox(height: (4).h),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: (9.5).sp,
                          fontWeight: FontWeight.w500,
                          color: darkText,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  _CustomerAmenityVisual _amenityVisualFor(String label) {
    final String normalized = _normalizeAmenityToken(label);
    if (_isAcToken(normalized)) {
      return const _CustomerAmenityVisual(
        assetPath: 'Assets/traveller_module/images/ac_icon_2.png',
        fallbackIcon: Icons.ac_unit_rounded,
      );
    }
    if (_isRecliningToken(normalized)) {
      return const _CustomerAmenityVisual(
        assetPath:
            'Assets/owner_module/owner_homescreen_assets/seat_puchback_icon.png',
        fallbackIcon: Icons.event_seat_rounded,
      );
    }
    if (_isTvToken(normalized)) {
      return const _CustomerAmenityVisual(
        assetPath: 'Assets/traveller_module/images/tv_icon_1.png',
        fallbackIcon: Icons.tv_rounded,
      );
    }
    if (_isWifiToken(normalized)) {
      return const _CustomerAmenityVisual(
        assetPath: 'Assets/traveller_module/images/wifi_icon_1.png',
        fallbackIcon: Icons.wifi_rounded,
      );
    }
    switch (normalized) {
      case 'music':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/home_assets/music_icon_1.png',
          fallbackIcon: Icons.music_note_rounded,
        );
      case 'charging':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/images/charging_icon_1.png',
          fallbackIcon: Icons.bolt_rounded,
        );
      case 'luggage':
      case 'luggage space':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/images/lagage_icon_2.png',
          fallbackIcon: Icons.luggage_rounded,
        );
      case 'gps tracker':
        return const _CustomerAmenityVisual(
          fallbackIcon: Icons.gps_fixed_rounded,
        );
      case 'first aid box':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/images/firstaid_icon_1.png',
          fallbackIcon: Icons.medical_services_outlined,
        );
      case 'water bottle holder':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/images/bottle_icon_1.png',
          fallbackIcon: Icons.local_drink_outlined,
        );
      case 'reading light':
        return const _CustomerAmenityVisual(
          fallbackIcon: Icons.lightbulb_outline,
        );
      case 'fire extinguisher':
        return const _CustomerAmenityVisual(
          assetPath: 'Assets/traveller_module/images/fireexit_icon_1.png',
          fallbackIcon: Icons.fire_extinguisher_outlined,
        );
      default:
        return const _CustomerAmenityVisual(
          fallbackIcon: Icons.check_circle_outline,
        );
    }
  }

  /// 8. Verification & Documents Section
  Widget _buildDocumentsSection() {
    if (_effectiveIsDemo ||
        (_hasStructuredVehicle && !_activeVehicle!.isDocumentsVerified)) {
      return Container(
        key: ValueKey(
          _effectiveIsDemo
              ? 'customer_demo_docs_notice'
              : 'customer_pending_verification_notice',
        ),
        width: double.infinity,
        padding: EdgeInsets.all((12).w),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
        ),
        child: Row(
          children: [
            Icon(
              _effectiveIsDemo
                  ? Icons.info_outline_rounded
                  : Icons.hourglass_top_rounded,
              color: const Color(0xFF475569),
              size: (18).sp,
            ),
            SizedBox(width: (8).w),
            Expanded(
              child: Text(
                _effectiveIsDemo
                    ? 'Demo Preview Only — Registration and compliance documents are not verified.'
                    : 'Verification Pending — Vehicle registration and compliance documents are awaiting admin review and kept private.',
                style: GoogleFonts.poppins(
                  fontSize: (12).sp,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF475569),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_hasStructuredVehicle && _effectiveIsDocumentsVerified) {
      final CustomerVehicleModel verifiedVehicle = _activeVehicle!;
      return Container(
        key: const ValueKey('customer_admin_verified_notice'),
        width: double.infinity,
        padding: EdgeInsets.all((12).w),
        decoration: BoxDecoration(
          color: const Color(0xB2F3FFF5),
          borderRadius: BorderRadius.circular((16).r),
          border: Border.all(color: const Color(0xFFD1FAE5), width: 0.8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: (10).r,
              spreadRadius: (1).r,
              offset: Offset(0, (3).h),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  'Assets/traveller_module/images/Verified.png',
                  width: (18).w,
                  height: (18).w,
                  fit: BoxFit.contain,
                  errorBuilder: (_, error, stackTrace) => Icon(
                    Icons.verified_user_outlined,
                    color: greenVerified,
                    size: (18).sp,
                  ),
                ),
                SizedBox(width: (6).w),
                Expanded(
                  child: Text(
                    'Verification & Documents',
                    style: GoogleFonts.poppins(
                      fontSize: (14).sp,
                      fontWeight: FontWeight.w700,
                      color: darkText,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: (10).h),
            Container(
              key: const ValueKey('customer_verification_summary'),
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: (10).w,
                vertical: (8).h,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular((10).r),
                border: Border.all(color: const Color(0xFFD1FAE5), width: 0.8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildVerificationSummaryLine('Vehicle Status: Verified'),
                  SizedBox(height: (4).h),
                  _buildVerificationSummaryLine(
                    'Document Verification: Completed',
                  ),
                  SizedBox(height: (4).h),
                  _buildVerificationSummaryLine('Compliance Status: Verified'),
                ],
              ),
            ),
            SizedBox(height: (10).h),
            _buildDocumentTile(
              key: const ValueKey('customer_doc_status_rc'),
              iconAsset: 'Assets/traveller_module/images/id_icon_1.png',
              fallbackIcon: Icons.badge_outlined,
              title: 'Vehicle RC',
              subtitle: verifiedVehicle.rcVerified
                  ? 'Registered Commercial Vehicle'
                  : 'Verification Pending',
              statusLabel: verifiedVehicle.rcVerified ? 'Verified' : 'Pending',
              isStatusVerified: verifiedVehicle.rcVerified,
            ),
            SizedBox(height: (8).h),
            _buildDocumentTile(
              key: const ValueKey('customer_doc_status_insurance'),
              iconAsset: 'Assets/traveller_module/images/document_icon_2.png',
              fallbackIcon: Icons.shield_outlined,
              title: 'Insurance Certificate',
              subtitle: verifiedVehicle.insuranceVerified
                  ? 'Commercial Policy Active'
                  : 'Verification Pending',
              statusLabel:
                  verifiedVehicle.insuranceVerified ? 'Verified' : 'Pending',
              isStatusVerified: verifiedVehicle.insuranceVerified,
            ),
            SizedBox(height: (8).h),
            _buildDocumentTile(
              key: const ValueKey('customer_doc_status_fitness'),
              iconAsset: 'Assets/traveller_module/images/firstaid_icon_1.png',
              fallbackIcon: Icons.verified_outlined,
              title: 'Fitness Certificate',
              subtitle: verifiedVehicle.fitnessVerified
                  ? 'Safety Inspection Approved'
                  : 'Verification Pending',
              statusLabel:
                  verifiedVehicle.fitnessVerified ? 'Verified' : 'Pending',
              isStatusVerified: verifiedVehicle.fitnessVerified,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: const Color(0xB2F3FFF5),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: const Color(0xFFD1FAE5), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: (10).r,
            spreadRadius: (1).r,
            offset: Offset(0, (3).h),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'Assets/traveller_module/images/Verified.png',
                width: (18).w,
                height: (18).w,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => Icon(
                  Icons.verified_user_outlined,
                  color: greenVerified,
                  size: (18).sp,
                ),
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: Text(
                  'Verification & Documents',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (10).h),
          Text(
            'Verification & compliance details are unavailable for this vehicle.',
            style: GoogleFonts.poppins(
              fontSize: (12).sp,
              color: mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationSummaryLine(String text) {
    return Row(
      children: [
        Icon(
          Icons.check_circle_rounded,
          color: greenVerified,
          size: (14).sp,
        ),
        SizedBox(width: (6).w),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: (11).sp,
              fontWeight: FontWeight.w600,
              color: darkText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentTile({
    Key? key,
    required String iconAsset,
    required IconData fallbackIcon,
    required String title,
    required String subtitle,
    String? statusLabel,
    bool isStatusVerified = true,
  }) {
    final Color statusColor =
        isStatusVerified ? greenVerified : const Color(0xFFB45309);
    final Color statusBgColor =
        isStatusVerified ? const Color(0xFFECFDF5) : const Color(0xFFFEF3C7);

    return Container(
      key: key,
      padding: EdgeInsets.symmetric(horizontal: (10).w, vertical: (7).h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular((10).r),
        border: Border.all(color: const Color(0xFFE2F5EB), width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: (6).r,
            offset: Offset(0, (2).h),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: (32).w,
            height: (32).w,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF7F8),
              borderRadius: BorderRadius.circular((8).r),
            ),
            child: Center(
              child: Image.asset(
                iconAsset,
                width: (16).w,
                height: (16).w,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stackTrace) => Icon(
                  fallbackIcon,
                  size: 16,
                  color: greenVerified,
                ),
              ),
            ),
          ),
          SizedBox(width: (10).w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: (12).sp,
                    fontWeight: FontWeight.w600,
                    color: darkText,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: (10).sp,
                    color: mutedText,
                  ),
                ),
              ],
            ),
          ),
          if (statusLabel != null)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: (8).w,
                vertical: (4).h,
              ),
              decoration: BoxDecoration(
                color: statusBgColor,
                borderRadius: BorderRadius.circular((20).r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isStatusVerified
                        ? Icons.check_circle_rounded
                        : Icons.schedule_rounded,
                    color: statusColor,
                    size: (13).sp,
                  ),
                  SizedBox(width: (4).w),
                  Text(
                    statusLabel,
                    style: GoogleFonts.poppins(
                      fontSize: (10.5).sp,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            )
          else
            Image.asset(
              'Assets/traveller_module/images/startick_icon_1.png',
              width: (16).w,
              height: (16).w,
              fit: BoxFit.contain,
              errorBuilder: (_, error, stackTrace) => Icon(
                Icons.check_circle_rounded,
                color: greenVerified,
                size: (16).sp,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBookedDatesSection(BusDetailData detail) {
    final bookedDates = detail.bookedDates;
    return Container(
      key: const ValueKey('bus_booked_dates_section'),
      width: double.infinity,
      padding: EdgeInsets.all((12).w),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular((16).r),
        border: Border.all(color: cardBorder, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: cyanBrandDark,
                size: (18).sp,
              ),
              SizedBox(width: (6).w),
              Expanded(
                child: Text(
                  'Availability & Booked Dates',
                  style: GoogleFonts.poppins(
                    fontSize: (14).sp,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: (8).h),
          if (bookedDates.isEmpty)
            Text(
              'No upcoming booked dates.',
              style: GoogleFonts.poppins(
                fontSize: (12).sp,
                color: mutedText,
              ),
            )
          else
            Column(
              children: bookedDates.map((bd) {
                return Padding(
                  padding: EdgeInsets.only(bottom: (6).h),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${bd.departDate} → ${bd.returnDate}',
                          style: GoogleFonts.poppins(
                            fontSize: (12).sp,
                            fontWeight: FontWeight.w600,
                            color: darkText,
                          ),
                        ),
                      ),
                      if (bd.statusName.isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: (8).w,
                            vertical: (3).h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7FA),
                            borderRadius: BorderRadius.circular((10).r),
                          ),
                          child: Text(
                            bd.statusName,
                            style: GoogleFonts.poppins(
                              fontSize: (10.5).sp,
                              fontWeight: FontWeight.w600,
                              color: cyanBrandDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
        ],
      ),
    );
  }

  /// 12. Bottom Sticky Action Bar
  Widget _buildBottomActionBar() {
    if (widget.isOwnerView) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: (10).r,
              offset: Offset(0, -(2).h),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: (50).h,
          child: ElevatedButton.icon(
            key: const ValueKey('owner_detail_edit_bus_button'),
            onPressed: _isDetailLoading ? null : _handleOwnerEditPressed,
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
            label: Text(
              'Edit Bus',
              style: GoogleFonts.poppins(
                fontSize: (16).sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: cyanBrand,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular((25).r),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: (16).w, vertical: (12).h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: (10).r,
            offset: Offset(0, -(2).h),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: () {
          final String heroImg =
              (_galleryImages.isNotEmpty ? _galleryImages.first : null) ??
                  widget.initialImage ??
                  (_resolvedBackendBusId != null
                      ? ''
                      : (_isTempo
                          ? 'Assets/traveller_module/home_assets/traveler_example_image_1.png'
                          : 'Assets/traveller_module/home_assets/bus_example_image_1.png'));
          final int? seats = _effectiveSeatingCapacity;
          final String? layout = _effectiveSeatingLayout;
          final String vehicleSpecs = seats != null
              ? '$seats Seater${layout != null ? ' · $layout' : ''}'
              : (_resolvedBackendBusId != null
                  ? ''
                  : (_isTempo
                      ? '30 Seater · 1 + 1 Executive'
                      : '49 Seater · 2 + 2 Pushback'));

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BookingScreen(
                vehicleId: _activeVehicle?.vehicleId ?? _resolvedBackendBusId,
                vehicle: _activeVehicle,
                vehicleTitle: _effectiveTitle,
                vehicleImage: heroImg,
                vehicleSpecs: vehicleSpecs,
              ),
            ),
          );
        },
        child: Container(
          height: (50).h,
          width: double.infinity,
          decoration: BoxDecoration(
            color: cyanBrand,
            borderRadius: BorderRadius.circular((25).r),
            boxShadow: [
              BoxShadow(
                color: cyanBrand.withValues(alpha: 0.35),
                blurRadius: (10).r,
                offset: Offset(0, (4).h),
              ),
            ],
          ),
          child: Center(
            child: Text(
              'Book Now',
              style: GoogleFonts.poppins(
                fontSize: (17).sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomerAmenityVisual {
  final String? assetPath;
  final IconData fallbackIcon;

  const _CustomerAmenityVisual({
    this.assetPath,
    required this.fallbackIcon,
  });
}

/// Speaker GIF/icon oriented with sound pointing towards the rate container without flipping in place
class _FlippingSpeaker extends StatelessWidget {
  const _FlippingSpeaker();

  @override
  Widget build(BuildContext context) {
    // Sound horn points to the left towards the rate container without changing place or flipping
    return Transform.scale(
      scaleX: -1.0,
      alignment: Alignment.center,
      child: Image.asset(
        'Assets/traveller_module/home_assets/view_screen_gif_1.gif',
        width: (34).w,
        height: (34).w,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, error, stackTrace) => Image.asset(
          'Assets/traveller_module/home_assets/animated_spearker_icon_1.png',
          width: (34).w,
          height: (34).w,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
