import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';

String _safeString(dynamic raw) {
  if (raw == null) return '';
  final trimmed = raw.toString().trim();
  final lower = trimmed.toLowerCase();
  if (lower == 'null' || lower == 'undefined') return '';
  return trimmed;
}

bool _parseBool(dynamic value) {
  if (value is bool) return value;
  if (value is num) return value == 1;
  final normalized = value?.toString().trim().toLowerCase() ?? '';
  return normalized == 'true' || normalized == '1' || normalized == 'yes';
}

bool? _parseNullableBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value == 1;
  final normalized = value.toString().trim().toLowerCase();
  if (normalized.isEmpty || normalized == 'null' || normalized == 'undefined') {
    return null;
  }
  if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
    return true;
  }
  if (normalized == 'false' || normalized == '0' || normalized == 'no') {
    return false;
  }
  return null;
}

int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  final trimmed = _safeString(value);
  if (trimmed.isEmpty) return null;
  return int.tryParse(trimmed) ?? double.tryParse(trimmed)?.toInt();
}

String _formatPricePerKmText(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final numVal = double.tryParse(trimmed);
  if (numVal == null) return trimmed;
  if (numVal == numVal.roundToDouble()) {
    return numVal.toInt().toString();
  }
  return numVal.toString();
}

String _normalizePositiveBusId(dynamic raw) {
  final s = _safeString(raw);
  if (s.isEmpty) return '';
  final numeric = int.tryParse(s);
  if (numeric != null && numeric <= 0) return '';
  if (s == '0') return '';
  return s;
}

/// Response model for API `2526` (Wishlist Toggle).
class WishlistToggleResponseModel {
  final bool error;
  final String errorMsg;
  final bool? liked;
  final String busId;
  final int? count;
  final Map<String, dynamic> rawJson;

  const WishlistToggleResponseModel({
    required this.error,
    required this.errorMsg,
    required this.liked,
    required this.busId,
    required this.count,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  factory WishlistToggleResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return WishlistToggleResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      liked: _parseNullableBool(json['liked'] ?? dataMap['liked']),
      busId: _normalizePositiveBusId(json['bus_id'] ?? dataMap['bus_id']),
      count: _parseInt(json['count'] ?? dataMap['count']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response model for API `2527` (Wishlist Remove).
class WishlistRemoveResponseModel {
  final bool error;
  final String errorMsg;
  final bool liked;
  final String busId;
  final int? count;
  final Map<String, dynamic> rawJson;

  const WishlistRemoveResponseModel({
    required this.error,
    required this.errorMsg,
    required this.liked,
    required this.busId,
    required this.count,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  factory WishlistRemoveResponseModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final dataMap = rawData is Map
        ? rawData.map((k, v) => MapEntry(k.toString(), v))
        : const <String, dynamic>{};

    return WishlistRemoveResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      liked: _parseNullableBool(json['liked'] ?? dataMap['liked']) ?? false,
      busId: _normalizePositiveBusId(json['bus_id'] ?? dataMap['bus_id']),
      count: _parseInt(json['count'] ?? dataMap['count']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response model for API `2529` (Wishlist IDs) returning `data: [3]`.
class WishlistIdsResponseModel {
  final bool error;
  final String errorMsg;
  final int count;
  final List<String> data;
  final Map<String, dynamic> rawJson;

  const WishlistIdsResponseModel({
    required this.error,
    required this.errorMsg,
    required this.count,
    required this.data,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  Set<String> get busIdSet => Set<String>.unmodifiable(data);

  List<int> get busIdsAsInts => data
      .map(int.tryParse)
      .whereType<int>()
      .toList(growable: false);

  factory WishlistIdsResponseModel.fromJson(Map<String, dynamic> json) {
    final List<String> parsedIds = <String>[];
    final seen = <String>{};
    final dynamic rawData = json['data'];

    if (rawData is List) {
      for (final entry in rawData) {
        if (entry == null || entry is Map || entry is List) {
          continue;
        }
        final id = _normalizePositiveBusId(entry);
        if (id.isNotEmpty && seen.add(id)) {
          parsedIds.add(id);
        }
      }
    }

    return WishlistIdsResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      count: _parseInt(json['count']) ?? parsedIds.length,
      data: List<String>.unmodifiable(parsedIds),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Single wishlisted vehicle returned inside API `2528` (`data[]`).
///
/// Preserves distinct [wishlistId] (`wishlist_id`), [id], and [busId] (`bus_id`),
/// always using [busId] for vehicle identification, detail view, and removal.
class WishlistBusItem {
  final String wishlistId;
  final String id;
  final String busId;
  final String ledId;
  final String busName;
  final String busNumber;
  final String category;
  final String categoryName;
  final int? seats;
  final String acType;
  final String acTypeName;
  final String seatingLayoutName;
  final String fuelTypeName;
  final String pricePerKm;
  final String city;
  final String state;
  final int? year;
  final String rating;
  final int? reviewsCount;
  final String description;
  final String coverPhotoUrl;
  final bool? isVerified;
  final String status;
  final String statusName;
  final String ownerName;
  final String ownerMobile;
  final bool liked;
  final String likedAt;
  final Map<String, dynamic> rawJson;

  const WishlistBusItem({
    required this.wishlistId,
    required this.id,
    required this.busId,
    required this.ledId,
    required this.busName,
    required this.busNumber,
    required this.category,
    required this.categoryName,
    this.seats,
    required this.acType,
    required this.acTypeName,
    required this.seatingLayoutName,
    required this.fuelTypeName,
    required this.pricePerKm,
    required this.city,
    required this.state,
    this.year,
    required this.rating,
    this.reviewsCount,
    required this.description,
    required this.coverPhotoUrl,
    this.isVerified,
    required this.status,
    required this.statusName,
    required this.ownerName,
    required this.ownerMobile,
    required this.liked,
    required this.likedAt,
    required this.rawJson,
  });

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

  bool get isAc =>
      resolvedAcTypeLabel.toLowerCase() == 'ac' || acType.trim() == '1';

  String get specsSummary {
    final parts = <String>[
      if (seats != null && seats! > 0) '$seats Seater',
      if (resolvedAcTypeLabel.isNotEmpty) resolvedAcTypeLabel,
      if (city.isNotEmpty) city,
      if (pricePerKm.isNotEmpty) '₹$pricePerKm/km',
    ];
    return parts.isNotEmpty ? parts.join(' · ') : resolvedCategoryLabel;
  }

  CustomerVehicleModel toCustomerVehicleModel() {
    final catLabel = resolvedCategoryLabel;
    final mappedCategory = catLabel.isNotEmpty
        ? (OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
                catLabel,
              ) ??
              catLabel)
        : null;
    final formattedPrice = _formatPricePerKmText(pricePerKm);
    final String? priceBadge =
        formattedPrice.isNotEmpty ? '₹$formattedPrice/km' : null;
    final String? reviewsText =
        reviewsCount != null ? '($reviewsCount)' : null;
    final bool verifiedDocs = isVerified == true;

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
      vehicleId: busId,
      vehicleName: busName,
      vehicleType: catLabel.isNotEmpty ? catLabel : null,
      category: mappedCategory,
      regNumber: busNumber.isNotEmpty ? busNumber : null,
      seatingCapacity: seats,
      mfgYear: year,
      fuelType: fuelTypeName.isNotEmpty ? fuelTypeName : null,
      seatingLayout: seatingLayoutName.isNotEmpty ? seatingLayoutName : null,
      hasAc: resolvedAcTypeLabel.isNotEmpty ? isAc : null,
      acFacilityType:
          resolvedAcTypeLabel.isNotEmpty ? resolvedAcTypeLabel : null,
      exteriorPhoto: coverPhotoUrl.isNotEmpty ? coverPhotoUrl : null,
      hasExplicitGallery: coverPhotoUrl.isNotEmpty,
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
      verificationStatus: verifiedDocs ? 'Verified' : null,
    );
  }

  WishlistItem toWishlistItem() {
    return WishlistItem(
      vehicleId: busId,
      title: busName,
      imageAsset: coverPhotoUrl,
      rating: rating.isNotEmpty ? rating : '',
      subtitle: description.isNotEmpty ? description : specsSummary,
      specs: specsSummary,
      vehicle: toCustomerVehicleModel(),
    );
  }

  factory WishlistBusItem.fromJson(Map<String, dynamic> json) {
    final resolvedBusId = _normalizePositiveBusId(
      json['bus_id'] ?? json['vehicle_id'],
    );
    final rawCover = _safeString(json['cover_photo'] ?? json['image']);
    return WishlistBusItem(
      wishlistId: _safeString(json['wishlist_id']),
      id: _safeString(json['id']),
      busId: resolvedBusId,
      ledId: _safeString(json['led_id']),
      busName: _safeString(json['bus_name'] ?? json['name']),
      busNumber: _safeString(json['bus_number'] ?? json['reg_number']),
      category: _safeString(json['category']),
      categoryName: _safeString(json['category_name']),
      seats: _parseInt(json['seats'] ?? json['seating_capacity']),
      acType: _safeString(json['ac_type']),
      acTypeName: _safeString(json['ac_type_name']),
      seatingLayoutName: _safeString(json['seating_layout_name']),
      fuelTypeName: _safeString(json['fuel_type_name']),
      pricePerKm: _formatPricePerKmText(_safeString(json['price_per_km'])),
      city: _safeString(json['city']),
      state: _safeString(json['state']),
      year: _parseInt(json['year'] ?? json['mfg_year']),
      rating: _safeString(json['rating']),
      reviewsCount: _parseInt(json['reviews_count'] ?? json['review_count']),
      description: _safeString(json['description']),
      coverPhotoUrl: ApiConfig.resolveMediaUrl(rawCover),
      isVerified: _parseNullableBool(json['is_verified'] ?? json['verified']),
      status: _safeString(json['status']),
      statusName: _safeString(json['status_name']),
      ownerName: _safeString(json['owner_name']),
      ownerMobile: _safeString(json['owner_mobile']),
      liked: _parseNullableBool(json['liked']) ?? true,
      likedAt: _safeString(json['liked_at']),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

/// Response wrapper for API `2528` (Wishlist View).
class WishlistViewResponseModel {
  final bool error;
  final String errorMsg;
  final int count;
  final List<WishlistBusItem> data;
  final Map<String, dynamic> rawJson;

  const WishlistViewResponseModel({
    required this.error,
    required this.errorMsg,
    required this.count,
    required this.data,
    required this.rawJson,
  });

  bool get isSuccess => !error;

  factory WishlistViewResponseModel.fromJson(Map<String, dynamic> json) {
    final List<WishlistBusItem> parsedItems = <WishlistBusItem>[];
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
        final item = WishlistBusItem.fromJson(itemMap);
        if (item.busId.isNotEmpty) {
          parsedItems.add(item);
        }
      }
    }

    return WishlistViewResponseModel(
      error: _parseBool(json['error']),
      errorMsg: _safeString(
        json['error_msg'] ?? json['message'] ?? json['msg'],
      ),
      count: _parseInt(json['count']) ?? parsedItems.length,
      data: List<WishlistBusItem>.unmodifiable(parsedItems),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

