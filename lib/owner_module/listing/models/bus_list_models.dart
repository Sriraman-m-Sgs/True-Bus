import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

String _safeString(dynamic raw) {
  if (raw == null) return '';
  final s = raw.toString().trim();
  if (s.toLowerCase() == 'null') return '';
  return s;
}

int? _safeInt(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  final s = raw.toString().trim();
  if (s.isEmpty) return null;
  return int.tryParse(s) ?? double.tryParse(s)?.toInt();
}

bool? _safeNullableBool(dynamic raw) {
  if (raw == null) return null;
  if (raw is bool) return raw;
  if (raw is num) return raw == 1;
  final lower = raw.toString().trim().toLowerCase();
  if (lower == 'true' || lower == '1' || lower == 'yes') return true;
  if (lower == 'false' || lower == '0' || lower == 'no') return false;
  return null;
}

bool _isValidBackendId(String id) {
  final trimmed = id.trim();
  if (trimmed.isEmpty ||
      trimmed == '0' ||
      trimmed.toLowerCase() == 'null' ||
      trimmed.startsWith('veh_owner_')) {
    return false;
  }
  final numeric = int.tryParse(trimmed);
  if (numeric != null && numeric <= 0) return false;
  return true;
}

String _formatPricePerKmText(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final numVal = double.tryParse(trimmed);
  if (numVal == null) return trimmed;
  if (numVal == numVal.truncateToDouble()) {
    return numVal.toInt().toString();
  }
  return numVal.toString();
}

String _resolveBackendMediaUrl(dynamic raw) {
  final s = _safeString(raw);
  if (s.isEmpty) return '';
  return ApiConfig.resolveMediaUrl(s);
}

List<String> _parseStringList(dynamic raw) {
  if (raw is List) {
    final result = <String>[];
    final seen = <String>{};
    for (final item in raw) {
      final s = _safeString(item);
      if (s.isNotEmpty && seen.add(s.toLowerCase())) {
        result.add(s);
      }
    }
    return List<String>.unmodifiable(result);
  }
  final s = _safeString(raw);
  if (s.isEmpty) return const <String>[];
  return List<String>.unmodifiable(
    s.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
  );
}

List<String> _parseMediaUrlList(dynamic raw) {
  if (raw is! List) return const <String>[];
  final urls = <String>[];
  final seen = <String>{};
  for (final item in raw) {
    String url = '';
    if (item is Map) {
      url = _resolveBackendMediaUrl(
        item['url'] ?? item['image'] ?? item['path'] ?? item['photo'],
      );
    } else {
      url = _resolveBackendMediaUrl(item);
    }
    if (url.isNotEmpty && seen.add(url)) {
      urls.add(url);
    }
  }
  return List<String>.unmodifiable(urls);
}

({List<String> names, List<String> ids}) _parseAmenitiesPayload(
  Map<String, dynamic> json,
) {
  final List<String> ids = <String>[];
  final List<String> names = <String>[];
  final seenIds = <String>{};
  final seenNames = <String>{};

  void addId(String rawId) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return;
    if (seenIds.add(trimmed)) {
      ids.add(trimmed);
    }
  }

  void addName(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return;
    if (seenNames.add(trimmed.toLowerCase())) {
      names.add(trimmed);
    }
  }

  void ingestRaw(dynamic raw, {bool preferNames = false}) {
    if (raw == null) return;
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final m = item.map((k, v) => MapEntry(k.toString(), v));
          final id = _safeString(m['value'] ?? m['id']);
          final name = _safeString(m['name'] ?? m['label'] ?? m['title']);
          if (id.isNotEmpty) addId(id);
          if (name.isNotEmpty) {
            addName(name);
          } else if (id.isNotEmpty) {
            final resolved = OwnerListingDropdownConfig.resolveLabelForId(
              OwnerListingDropdownConfig.amenityEntries,
              id,
            );
            if (resolved != null) addName(resolved);
          }
        } else {
          final token = _safeString(item);
          if (token.isEmpty) continue;
          if (preferNames) {
            addName(token);
          } else if (RegExp(r'^\d+$').hasMatch(token)) {
            addId(token);
            final resolved = OwnerListingDropdownConfig.resolveLabelForId(
              OwnerListingDropdownConfig.amenityEntries,
              token,
            );
            if (resolved != null) addName(resolved);
          } else {
            addName(token);
          }
        }
      }
      return;
    }

    final csv = _safeString(raw);
    if (csv.isEmpty) return;
    for (final part in csv.split(',')) {
      final token = part.trim();
      if (token.isEmpty) continue;
      if (preferNames) {
        addName(token);
      } else if (RegExp(r'^\d+$').hasMatch(token)) {
        addId(token);
        final resolved = OwnerListingDropdownConfig.resolveLabelForId(
          OwnerListingDropdownConfig.amenityEntries,
          token,
        );
        if (resolved != null) addName(resolved);
      } else {
        addName(token);
      }
    }
  }

  ingestRaw(json['amenity_names'] ?? json['amenities_names'], preferNames: true);
  ingestRaw(json['amenities'] ?? json['amenity_ids']);

  return (
    names: List<String>.unmodifiable(names),
    ids: List<String>.unmodifiable(ids),
  );
}

/// Booked trip range returned inside API `2514` (`booked_dates[]`).
class BusBookedDate {
  final String departDate;
  final String returnDate;
  final String status;
  final String statusName;

  const BusBookedDate({
    required this.departDate,
    required this.returnDate,
    required this.status,
    required this.statusName,
  });

  factory BusBookedDate.fromJson(Map<String, dynamic> json) {
    return BusBookedDate(
      departDate: _safeString(json['depart_date'] ?? json['start_date']),
      returnDate: _safeString(json['return_date'] ?? json['end_date']),
      status: _safeString(json['status']),
      statusName: _safeString(json['status_name']),
    );
  }
}

/// Summary record returned by API `2516` (Owner My Buses List) and
/// API `2515` (Public Bus List).
class BusSummaryItem {
  final String id;
  final String busName;
  final String busNumber;
  final String category;
  final String categoryName;
  final int? seats;
  final String acType;
  final String acTypeName;
  final String seatingLayout;
  final String seatingLayoutName;
  final String fuelType;
  final String fuelTypeName;
  final String pricePerKm;
  final String city;
  final String state;
  final int? year;
  final String status;
  final String statusName;
  final String verificationStatus;
  final bool? isVerified;
  final String rating;
  final int? reviewCount;
  final String description;
  final int bookingsTotal;
  final int bookingsPending;
  final bool hasBackendBookingCounts;
  final String coverPhotoUrl;
  final List<String> galleryUrls;
  final List<String> amenityNames;
  final List<String> amenityIds;
  final String rcDocUrl;
  final String permitDocUrl;
  final String fcDocUrl;
  final Map<String, dynamic> rawJson;

  const BusSummaryItem({
    required this.id,
    required this.busName,
    required this.busNumber,
    required this.category,
    required this.categoryName,
    this.seats,
    required this.acType,
    required this.acTypeName,
    required this.seatingLayout,
    required this.seatingLayoutName,
    required this.fuelType,
    required this.fuelTypeName,
    required this.pricePerKm,
    required this.city,
    required this.state,
    this.year,
    required this.status,
    required this.statusName,
    required this.verificationStatus,
    this.isVerified,
    required this.rating,
    this.reviewCount,
    required this.description,
    required this.bookingsTotal,
    required this.bookingsPending,
    this.hasBackendBookingCounts = false,
    required this.coverPhotoUrl,
    required this.galleryUrls,
    required this.amenityNames,
    required this.amenityIds,
    required this.rcDocUrl,
    required this.permitDocUrl,
    required this.fcDocUrl,
    required this.rawJson,
  });

  bool get hasExplicitVerificationStatus =>
      isVerified != null || verificationStatus.trim().isNotEmpty;

  String get resolvedCategoryLabel {
    if (categoryName.isNotEmpty) return categoryName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.vehicleCategoryEntries,
      category,
    );
    return fromConfig ?? category;
  }

  String get resolvedAcTypeLabel {
    if (acTypeName.isNotEmpty) return acTypeName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.acTypeEntries,
      acType,
    );
    return fromConfig ?? acType;
  }

  String get resolvedStatusLabel {
    if (statusName.isNotEmpty) return statusName;
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.listingStatusEntries,
      status,
    );
    if (fromConfig != null) return fromConfig;
    switch (status.trim()) {
      case '1':
        return 'Active';
      case '2':
        return 'Paused';
      case '3':
        return 'Under Maintenance';
      default:
        return '';
    }
  }

  String get resolvedFuelTypeLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.fuelTypeEntries,
      fuelType,
    );
    if (fromConfig != null) return fromConfig;
    return fuelTypeName.isNotEmpty ? fuelTypeName : fuelType;
  }

  List<String> get resolvedAmenityLabels {
    final labels = <String>[];
    final seen = <String>{};
    for (final name in amenityNames) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        labels.add(trimmed);
      }
    }
    for (final rawId in amenityIds) {
      final trimmedId = rawId.trim();
      if (trimmedId.isEmpty) continue;
      final resolved = OwnerListingDropdownConfig.resolveLabelForId(
        OwnerListingDropdownConfig.amenityEntries,
        trimmedId,
      );
      final candidate = (resolved != null && resolved.trim().isNotEmpty)
          ? resolved.trim()
          : '';
      if (candidate.isNotEmpty && seen.add(candidate.toLowerCase())) {
        labels.add(candidate);
      }
    }
    return List<String>.unmodifiable(labels);
  }

  bool get isAc {
    final label = resolvedAcTypeLabel.trim().toLowerCase();
    if (label.isNotEmpty) {
      if (label.contains('non')) return false;
      if (label == 'ac' || label == 'air conditioned') return true;
    }
    return acType.trim() == '1';
  }

  bool get isActive =>
      status.trim() == '1' || resolvedStatusLabel.toLowerCase() == 'active';

  bool get isPaused =>
      status.trim() == '2' || resolvedStatusLabel.toLowerCase() == 'paused';

  bool get isUnderMaintenance =>
      status.trim() == '3' ||
      resolvedStatusLabel.toLowerCase().contains('maintenance');

  bool get supportsQuickStatusToggle =>
      !isUnderMaintenance && (isActive || isPaused);

  CustomerVehicleModel toCustomerVehicleModel() {
    final catLabel = resolvedCategoryLabel;
    final fuelLabel = resolvedFuelTypeLabel;
    final effectiveAmenities = resolvedAmenityLabels;
    final mappedTravellerCat = catLabel.isNotEmpty
        ? (OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
                catLabel,
              ) ??
              catLabel)
        : null;
    final resolvedPrice = _formatPricePerKmText(pricePerKm);
    final String? priceBadge =
        resolvedPrice.isNotEmpty ? '₹$resolvedPrice/km' : null;
    final String? reviewsText =
        reviewCount != null ? '($reviewCount)' : null;
    final bool verifiedDocs = isVerified == true ||
        verificationStatus.toLowerCase().contains('verified');

    final List<Map<String, String>> builtTags = <Map<String, String>>[
      if (seats != null && seats! > 0)
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': '$seats Seater',
        },
      if (isAc)
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'label': 'AC',
        },
      if (city.isNotEmpty)
        {
          'icon': 'Assets/traveller_module/home_assets/location_icon_1.png',
          'label': city,
        },
    ];

    return CustomerVehicleModel(
      vehicleId: id,
      vehicleName: busName,
      vehicleType: catLabel.isNotEmpty ? catLabel : null,
      category: mappedTravellerCat,
      regNumber: busNumber.isNotEmpty ? busNumber : null,
      seatingCapacity: seats,
      mfgYear: year,
      fuelType: fuelLabel.isNotEmpty ? fuelLabel : null,
      seatingLayout: seatingLayoutName.isNotEmpty ? seatingLayoutName : null,
      hasAc: resolvedAcTypeLabel.isNotEmpty ? isAc : null,
      acFacilityType: resolvedAcTypeLabel.isNotEmpty ? resolvedAcTypeLabel : null,
      amenities: effectiveAmenities,
      hasExplicitAmenities: effectiveAmenities.isNotEmpty,
      exteriorPhoto: coverPhotoUrl.isNotEmpty ? coverPhotoUrl : null,
      additionalPhotos: galleryUrls,
      hasExplicitGallery: coverPhotoUrl.isNotEmpty || galleryUrls.isNotEmpty,
      serviceAreas: <String>[
        if (city.isNotEmpty) city,
        if (state.isNotEmpty) state,
      ],
      rating: rating.isNotEmpty ? rating : null,
      reviews: reviewsText,
      description: description.isNotEmpty ? description : null,
      priceText: priceBadge,
      feature: priceBadge ?? (city.isNotEmpty ? city : null),
      tags: builtTags,
      isDemo: false,
      isDocumentsVerified: verifiedDocs,
      rcVerified: verifiedDocs,
      insuranceVerified: verifiedDocs,
      fitnessVerified: verifiedDocs,
      approvalStatus: verifiedDocs ? 'approved' : null,
      verificationStatus:
          verificationStatus.isNotEmpty ? verificationStatus : null,
    );
  }

  factory BusSummaryItem.fromJson(Map<String, dynamic> json) {
    final parsedAmenities = _parseAmenitiesPayload(json);
    final rawRating = _safeString(json['rating']);
    final rawCover = _resolveBackendMediaUrl(
      json['cover_photo'] ?? json['cover_image'] ?? json['image'],
    );
    final gallery = _parseMediaUrlList(json['gallery'] ?? json['gallery_images']);
    final parsedBookingsTotal = _safeInt(json['bookings_total']);
    final parsedBookingsPending = _safeInt(json['bookings_pending']);
    final hasBookingCounts =
        parsedBookingsTotal != null || parsedBookingsPending != null;

    return BusSummaryItem(
      id: _safeString(json['id'] ?? json['bus_id']),
      busName: _safeString(json['bus_name'] ?? json['name']),
      busNumber: _safeString(json['bus_number'] ?? json['reg_number']),
      category: _safeString(json['category']),
      categoryName: _safeString(json['category_name']),
      seats: _safeInt(json['seats'] ?? json['seating_capacity']),
      acType: _safeString(json['ac_type']),
      acTypeName: _safeString(json['ac_type_name']),
      seatingLayout: _safeString(json['seating_layout']),
      seatingLayoutName: _safeString(json['seating_layout_name']),
      fuelType: _safeString(json['fuel_type']),
      fuelTypeName: _safeString(json['fuel_type_name']),
      pricePerKm: _formatPricePerKmText(_safeString(json['price_per_km'])),
      city: _safeString(json['city']),
      state: _safeString(json['state']),
      year: _safeInt(json['year'] ?? json['mfg_year']),
      status: _safeString(json['status']),
      statusName: _safeString(json['status_name']),
      verificationStatus: _safeString(
        json['verification_status_name'] ??
            json['verification_status'] ??
            json['verification_badge'],
      ),
      isVerified: _safeNullableBool(
        json['is_verified'] ?? json['verified'],
      ),
      rating: rawRating,
      reviewCount: _safeInt(json['review_count'] ?? json['reviews_count']),
      description: _safeString(json['description']),
      bookingsTotal: parsedBookingsTotal ?? 0,
      bookingsPending: parsedBookingsPending ?? 0,
      hasBackendBookingCounts: hasBookingCounts,
      coverPhotoUrl: rawCover,
      galleryUrls: gallery,
      amenityNames: parsedAmenities.names,
      amenityIds: parsedAmenities.ids,
      rcDocUrl: _resolveBackendMediaUrl(json['rc_doc']),
      permitDocUrl: _resolveBackendMediaUrl(json['permit_doc']),
      fcDocUrl: _resolveBackendMediaUrl(json['fc_doc']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Shared response model for API `2516` (Owner My Buses) and
/// API `2515` (Public Bus List).
class BusListResponseModel {
  final bool error;
  final String errorMsg;
  final int count;
  final List<BusSummaryItem> data;
  final Map<String, dynamic> rawJson;

  const BusListResponseModel({
    required this.error,
    required this.errorMsg,
    required this.count,
    required this.data,
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  factory BusListResponseModel.fromJson(Map<String, dynamic> json) {
    final List<BusSummaryItem> parsedItems = <BusSummaryItem>[];
    final rawData = json['data'];
    if (rawData is List) {
      for (final rawEntry in rawData) {
        Map<String, dynamic>? itemMap;
        if (rawEntry is Map<String, dynamic>) {
          itemMap = rawEntry;
        } else if (rawEntry is Map) {
          itemMap = rawEntry.map((k, v) => MapEntry(k.toString(), v));
        }
        if (itemMap == null) continue;
        final item = BusSummaryItem.fromJson(itemMap);
        if (_isValidBackendId(item.id)) {
          parsedItems.add(item);
        }
      }
    }

    final parsedCount = _safeInt(json['count']) ?? parsedItems.length;
    return BusListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(json['error_msg'] ?? json['message']),
      count: parsedCount,
      data: List<BusSummaryItem>.unmodifiable(parsedItems),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Detailed bus payload returned by API `2514` (Bus Detail View).
class BusDetailData {
  final String id;
  final String ownerId;
  final String ownerName;
  final String ownerMobile;
  final String busName;
  final String busNumber;
  final String category;
  final String categoryName;
  final int? seats;
  final String acType;
  final String acTypeName;
  final String seatingLayout;
  final String seatingLayoutName;
  final String fuelType;
  final String fuelTypeName;
  final String pricePerKm;
  final String city;
  final String state;
  final int? year;
  final String rating;
  final int? reviewCount;
  final List<String> amenityNames;
  final List<String> amenityIds;
  final String description;
  final String coverPhotoUrl;
  final List<String> galleryUrls;
  final String rcDocUrl;
  final String permitDocUrl;
  final String fcDocUrl;
  final String verificationStatus;
  final bool? isVerified;
  final String status;
  final String statusName;
  final List<BusBookedDate> bookedDates;
  final Map<String, dynamic> rawJson;

  const BusDetailData({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.ownerMobile,
    required this.busName,
    required this.busNumber,
    required this.category,
    required this.categoryName,
    this.seats,
    required this.acType,
    required this.acTypeName,
    required this.seatingLayout,
    required this.seatingLayoutName,
    required this.fuelType,
    required this.fuelTypeName,
    required this.pricePerKm,
    required this.city,
    required this.state,
    this.year,
    required this.rating,
    this.reviewCount,
    required this.amenityNames,
    required this.amenityIds,
    required this.description,
    required this.coverPhotoUrl,
    required this.galleryUrls,
    required this.rcDocUrl,
    required this.permitDocUrl,
    required this.fcDocUrl,
    required this.verificationStatus,
    this.isVerified,
    required this.status,
    required this.statusName,
    required this.bookedDates,
    required this.rawJson,
  });

  String get resolvedCategoryLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.vehicleCategoryEntries,
      category,
    );
    if (fromConfig != null) return fromConfig;
    return categoryName.isNotEmpty ? categoryName : category;
  }

  String get resolvedAcTypeLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.acTypeEntries,
      acType,
    );
    if (fromConfig != null) return fromConfig;
    return acTypeName.isNotEmpty ? acTypeName : acType;
  }

  String get resolvedSeatingLayoutLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.seatingLayoutEntries,
      seatingLayout,
    );
    if (fromConfig != null) return fromConfig;
    return seatingLayoutName.isNotEmpty ? seatingLayoutName : seatingLayout;
  }

  String get resolvedFuelTypeLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.fuelTypeEntries,
      fuelType,
    );
    if (fromConfig != null) return fromConfig;
    return fuelTypeName.isNotEmpty ? fuelTypeName : fuelType;
  }

  String get resolvedStatusLabel {
    final fromConfig = OwnerListingDropdownConfig.resolveLabelForId(
      OwnerListingDropdownConfig.listingStatusEntries,
      status,
    );
    if (fromConfig != null) return fromConfig;
    if (statusName.isNotEmpty) {
      return statusName.toLowerCase() == 'maintenance'
          ? 'Under Maintenance'
          : statusName;
    }
    switch (status.trim()) {
      case '1':
        return 'Active';
      case '2':
        return 'Paused';
      case '3':
        return 'Under Maintenance';
      default:
        return OwnerListingDropdownConfig.defaultListingStatus;
    }
  }

  /// Resolves amenity names using both returned names and API `2508` IDs.
  List<String> get resolvedAmenityLabels {
    final labels = <String>[];
    final seen = <String>{};
    for (final name in amenityNames) {
      final trimmed = name.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed.toLowerCase())) {
        labels.add(trimmed);
      }
    }
    for (final id in amenityIds) {
      final resolved = OwnerListingDropdownConfig.resolveLabelForId(
        OwnerListingDropdownConfig.amenityEntries,
        id,
      );
      if (resolved != null && seen.add(resolved.toLowerCase())) {
        labels.add(resolved);
      }
    }
    return List<String>.unmodifiable(labels);
  }

  bool get isAc =>
      resolvedAcTypeLabel.toLowerCase() == 'ac' || acType.trim() == '1';

  /// Converts detail data to [CustomerVehicleModel] without exposing private
  /// Owner document paths/URLs (`rcDocUrl`, `permitDocUrl`, `fcDocUrl`).
  CustomerVehicleModel toCustomerVehicleModel() {
    final catLabel = resolvedCategoryLabel;
    final mappedCat = catLabel.isNotEmpty
        ? (OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
                catLabel,
              ) ??
              catLabel)
        : null;
    final formattedPrice = _formatPricePerKmText(pricePerKm);
    final String? priceBadge =
        formattedPrice.isNotEmpty ? '₹$formattedPrice/km' : null;
    final bool verified = isVerified == true ||
        verificationStatus.toLowerCase().contains('verified');
    final bool rcFlag = verified || rcDocUrl.isNotEmpty;
    final bool fcFlag = verified || fcDocUrl.isNotEmpty;
    final luggageRaw = _safeString(rawJson['luggage_space']);
    final seatingConfigRaw = _safeString(rawJson['seating_configuration']);
    final acFacilityRaw = _safeString(rawJson['ac_facility_type']);
    final rawServiceAreas = _parseStringList(rawJson['service_areas']);
    final mergedServiceAreas = rawServiceAreas.isNotEmpty
        ? rawServiceAreas
        : <String>[
            if (city.isNotEmpty) city,
            if (state.isNotEmpty) state,
          ];
    final rawTripTypes = _parseStringList(rawJson['trip_types']);

    return CustomerVehicleModel(
      vehicleId: id,
      vehicleName: busName,
      vehicleType: catLabel.isNotEmpty ? catLabel : null,
      category: mappedCat,
      regNumber: busNumber.isNotEmpty ? busNumber : null,
      seatingCapacity: seats,
      mfgYear: year,
      luggageSpace: luggageRaw.isNotEmpty ? luggageRaw : null,
      fuelType: resolvedFuelTypeLabel.isNotEmpty ? resolvedFuelTypeLabel : null,
      seatingConfiguration:
          seatingConfigRaw.isNotEmpty ? seatingConfigRaw : null,
      seatingLayout:
          resolvedSeatingLayoutLabel.isNotEmpty ? resolvedSeatingLayoutLabel : null,
      hasAc: resolvedAcTypeLabel.isNotEmpty ? isAc : null,
      acFacilityType: acFacilityRaw.isNotEmpty
          ? acFacilityRaw
          : (resolvedAcTypeLabel.isNotEmpty ? resolvedAcTypeLabel : null),
      amenities: resolvedAmenityLabels,
      hasExplicitAmenities: true,
      exteriorPhoto: coverPhotoUrl.isNotEmpty ? coverPhotoUrl : null,
      interiorPhoto: galleryUrls.length > 1
          ? galleryUrls[1]
          : (galleryUrls.isNotEmpty ? galleryUrls.first : null),
      additionalPhotos: galleryUrls,
      hasExplicitGallery: coverPhotoUrl.isNotEmpty || galleryUrls.isNotEmpty,
      serviceAreas: mergedServiceAreas,
      tripTypes: rawTripTypes,
      rating: rating.isNotEmpty ? rating : null,
      reviews: reviewCount != null ? '($reviewCount reviews)' : null,
      description: description.isNotEmpty ? description : null,
      priceText: priceBadge,
      isDemo: false,
      isDocumentsVerified: verified,
      rcVerified: rcFlag,
      insuranceVerified: verified,
      fitnessVerified: fcFlag,
      approvalStatus: verified ? 'approved' : null,
      verificationStatus: verificationStatus.isNotEmpty
          ? verificationStatus
          : (verified ? 'Verified' : 'Verification Pending'),
    );
  }

  factory BusDetailData.fromJson(Map<String, dynamic> json) {
    final parsedAmenities = _parseAmenitiesPayload(json);
    final rawBooked = json['booked_dates'];
    final bookedList = <BusBookedDate>[];
    if (rawBooked is List) {
      for (final rawEntry in rawBooked) {
        if (rawEntry is Map<String, dynamic>) {
          bookedList.add(BusBookedDate.fromJson(rawEntry));
        } else if (rawEntry is Map) {
          bookedList.add(
            BusBookedDate.fromJson(
              rawEntry.map((k, v) => MapEntry(k.toString(), v)),
            ),
          );
        }
      }
    }

    return BusDetailData(
      id: _safeString(json['id'] ?? json['bus_id']),
      ownerId: _safeString(json['owner_id'] ?? json['user_id']),
      ownerName: _safeString(json['owner_name']),
      ownerMobile: _safeString(json['owner_mobile'] ?? json['mobile']),
      busName: _safeString(json['bus_name'] ?? json['name']),
      busNumber: _safeString(json['bus_number'] ?? json['reg_number']),
      category: _safeString(json['category']),
      categoryName: _safeString(json['category_name']),
      seats: _safeInt(json['seats'] ?? json['seating_capacity']),
      acType: _safeString(json['ac_type']),
      acTypeName: _safeString(json['ac_type_name']),
      seatingLayout: _safeString(json['seating_layout']),
      seatingLayoutName: _safeString(json['seating_layout_name']),
      fuelType: _safeString(json['fuel_type']),
      fuelTypeName: _safeString(json['fuel_type_name']),
      pricePerKm: _formatPricePerKmText(_safeString(json['price_per_km'])),
      city: _safeString(json['city']),
      state: _safeString(json['state']),
      year: _safeInt(json['year'] ?? json['mfg_year']),
      rating: _safeString(json['rating']),
      reviewCount: _safeInt(json['review_count'] ?? json['reviews_count']),
      amenityNames: parsedAmenities.names,
      amenityIds: parsedAmenities.ids,
      description: _safeString(json['description']),
      coverPhotoUrl: _resolveBackendMediaUrl(
        json['cover_photo'] ?? json['cover_image'] ?? json['image'],
      ),
      galleryUrls: _parseMediaUrlList(json['gallery'] ?? json['gallery_images']),
      rcDocUrl: _resolveBackendMediaUrl(json['rc_doc']),
      permitDocUrl: _resolveBackendMediaUrl(json['permit_doc']),
      fcDocUrl: _resolveBackendMediaUrl(json['fc_doc']),
      verificationStatus: _safeString(
        json['verification_status_name'] ??
            json['verification_status'] ??
            json['verification_badge'],
      ),
      isVerified: _safeNullableBool(
        json['is_verified'] ?? json['verified'],
      ),
      status: _safeString(json['status']),
      statusName: _safeString(json['status_name']),
      bookedDates: List<BusBookedDate>.unmodifiable(bookedList),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for API `2514` (Bus Detail View).
class BusDetailResponseModel {
  final bool error;
  final String errorMsg;
  final BusDetailData? data;
  final Map<String, dynamic> rawJson;

  const BusDetailResponseModel({
    required this.error,
    required this.errorMsg,
    required this.data,
    required this.rawJson,
  });

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  factory BusDetailResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    Map<String, dynamic>? detailMap;
    if (rawData is Map<String, dynamic>) {
      detailMap = rawData;
    } else if (rawData is Map) {
      detailMap = rawData.map((k, v) => MapEntry(k.toString(), v));
    }

    BusDetailData? parsed;
    if (detailMap != null) {
      // Some endpoints include `booked_dates` at root alongside `data`.
      if (!detailMap.containsKey('booked_dates') &&
          json.containsKey('booked_dates')) {
        detailMap = <String, dynamic>{
          ...detailMap,
          'booked_dates': json['booked_dates'],
        };
      }
      final candidate = BusDetailData.fromJson(detailMap);
      if (_isValidBackendId(candidate.id)) {
        parsed = candidate;
      }
    }

    return BusDetailResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(json['error_msg'] ?? json['message']),
      data: parsed,
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

