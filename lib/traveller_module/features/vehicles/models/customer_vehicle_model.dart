import 'dart:io';

import 'package:flutter/material.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';

/// Photo source type for Customer-facing vehicle media.
enum CustomerVehiclePhotoSourceType { asset, file, network }

/// Immutable Customer-facing vehicle presentation model unifying Home,
/// Vehicle Catalogue, Vehicle Details, Demo records, and Owner Preview mappings.
@immutable
class CustomerVehicleModel {
  final String? vehicleId;
  final String vehicleName;
  final String? vehicleType;
  final String? category;
  final String? regNumber;
  final int? seatingCapacity;
  final int? mfgYear;
  final String? luggageSpace;
  final String? fuelType;
  final String? seatingConfiguration;
  final String? seatingLayout;
  final bool? hasAc;
  final String? acFacilityType;
  final List<String> amenities;
  final String? exteriorPhoto;
  final String? interiorPhoto;
  final List<String> additionalPhotos;
  final List<String> serviceAreas;
  final List<String> tripTypes;

  // Existing catalogue/card presentation fields
  final String? rating;
  final String? reviews;
  final String? description;
  final String? priceText;
  final bool isDemo;
  /// True only when a backend/admin verification record explicitly marks the
  /// vehicle's compliance documents as verified. Never populated by local Owner drafts.
  final bool isDocumentsVerified;
  /// Safe public document verification flags (boolean status only, never private paths/URLs).
  final bool rcVerified;
  final bool insuranceVerified;
  final bool fitnessVerified;
  final String? approvalStatus;
  final String? verificationStatus;
  final String? featureIcon;
  final String? feature;
  final List<Map<String, String>> features;
  final List<Map<String, String>> tags;
  final List<String> suitableFor;
  final bool hasExplicitAmenities;
  final bool hasExplicitGallery;

  CustomerVehicleModel({
    this.vehicleId,
    required String vehicleName,
    String? vehicleType,
    String? category,
    String? regNumber,
    this.seatingCapacity,
    this.mfgYear,
    String? luggageSpace,
    String? fuelType,
    String? seatingConfiguration,
    String? seatingLayout,
    this.hasAc,
    String? acFacilityType,
    List<String> amenities = const <String>[],
    String? exteriorPhoto,
    String? interiorPhoto,
    List<String> additionalPhotos = const <String>[],
    List<String> serviceAreas = const <String>[],
    List<String> tripTypes = const <String>[],
    String? rating,
    String? reviews,
    String? description,
    String? priceText,
    this.isDemo = false,
    this.isDocumentsVerified = false,
    bool? rcVerified,
    bool? insuranceVerified,
    bool? fitnessVerified,
    String? approvalStatus,
    String? verificationStatus,
    String? featureIcon,
    String? feature,
    List<Map<String, String>> features = const <Map<String, String>>[],
    List<Map<String, String>> tags = const <Map<String, String>>[],
    List<String> suitableFor = const <String>[],
    this.hasExplicitAmenities = true,
    bool? hasExplicitGallery,
  })  : vehicleName = vehicleName.trim(),
        vehicleType = _cleanOptionalString(vehicleType),
        category = _cleanOptionalString(category),
        regNumber = _cleanOptionalString(regNumber)?.toUpperCase(),
        luggageSpace = _normalizeLuggageSpace(luggageSpace),
        fuelType = _cleanOptionalString(fuelType),
        seatingConfiguration = _cleanOptionalString(seatingConfiguration),
        seatingLayout = _cleanOptionalString(seatingLayout),
        acFacilityType = _cleanOptionalString(acFacilityType),
        approvalStatus = _cleanOptionalString(approvalStatus),
        verificationStatus = _cleanOptionalString(verificationStatus),
        amenities = _dedupeStrings(amenities),
        exteriorPhoto = _cleanOptionalString(exteriorPhoto),
        interiorPhoto = _cleanOptionalString(interiorPhoto),
        additionalPhotos = List<String>.unmodifiable(
          additionalPhotos
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        ),
        serviceAreas = _dedupeStrings(serviceAreas),
        tripTypes = _dedupeStrings(tripTypes),
        rating = _cleanOptionalString(rating),
        reviews = _cleanOptionalString(reviews),
        description = _cleanOptionalString(description),
        priceText = _cleanOptionalString(priceText),
        featureIcon = _cleanOptionalString(featureIcon),
        feature = _cleanOptionalString(feature),
        features = List<Map<String, String>>.unmodifiable(features),
        tags = List<Map<String, String>>.unmodifiable(tags),
        suitableFor = _dedupeStrings(suitableFor),
        rcVerified = !isDemo && (rcVerified ?? isDocumentsVerified),
        insuranceVerified =
            !isDemo && (insuranceVerified ?? isDocumentsVerified),
        fitnessVerified = !isDemo && (fitnessVerified ?? isDocumentsVerified),
        hasExplicitGallery = hasExplicitGallery ??
            (_cleanOptionalString(exteriorPhoto) != null ||
                _cleanOptionalString(interiorPhoto) != null ||
                additionalPhotos.any((e) => e.trim().isNotEmpty));

  /// Canonical gallery photo order: Exterior, then Interior, then Additional photos.
  List<String> get allPhotos => List<String>.unmodifiable(<String>[
        ?exteriorPhoto,
        ?interiorPhoto,
        ...additionalPhotos,
      ]);

  String? get primaryPhoto => allPhotos.isNotEmpty ? allPhotos.first : null;

  /// Common fallback description shown in Customer views when a vehicle's API
  /// description is null, empty, or whitespace-only.
  static const String fallbackDescription =
      'A comfortable and reliable travel option for your journey, with suitable facilities to make your trip convenient.';

  /// Resolves display-ready description text without altering raw model or
  /// API response data. Returns trimmed [rawDescription] when non-empty;
  /// otherwise returns [fallbackDescription].
  static String resolveDisplayDescription(String? rawDescription) {
    final cleaned = _cleanOptionalString(rawDescription);
    return cleaned ?? fallbackDescription;
  }

  /// Display-ready description for Customer screens using [fallbackDescription]
  /// whenever [description] is null, empty, or whitespace-only.
  String get displayDescription => resolveDisplayDescription(description);

  static const Set<String> _blockedDiscoveryStates = <String>{
    'pending',
    'under_review',
    'under review',
    'verification_pending',
    'verification pending',
    'rejected',
    'declined',
    'paused',
    'draft',
    'unverified',
  };

  /// Returns `true` only when every Step 1 & Step 2 mandatory vehicle
  /// specification field required by Owner Vehicle Listing is populated.
  bool get hasCompleteMandatoryInfo {
    final bool hasType =
        (vehicleType != null && vehicleType!.isNotEmpty) ||
        (category != null && category!.isNotEmpty);
    final bool hasStep1 =
        hasType &&
        vehicleName.isNotEmpty &&
        regNumber != null &&
        regNumber!.isNotEmpty &&
        seatingCapacity != null &&
        seatingCapacity! > 0 &&
        mfgYear != null &&
        mfgYear! > 0 &&
        luggageSpace != null &&
        luggageSpace!.isNotEmpty &&
        fuelType != null &&
        fuelType!.isNotEmpty &&
        seatingConfiguration != null &&
        seatingConfiguration!.isNotEmpty &&
        seatingLayout != null &&
        seatingLayout!.isNotEmpty &&
        (effectiveHasAc != true ||
            (acFacilityType != null &&
                acFacilityType!.isNotEmpty &&
                acFacilityType!.toLowerCase() != 'other'));

    final bool hasStep2 =
        exteriorPhoto != null &&
        exteriorPhoto!.isNotEmpty &&
        interiorPhoto != null &&
        interiorPhoto!.isNotEmpty &&
        serviceAreas.isNotEmpty &&
        tripTypes.isNotEmpty;

    return hasStep1 && hasStep2;
  }

  /// Returns `true` only when this listing is non-demo, not blocked/pending,
  /// explicitly document-verified (including individual RC, Insurance & Fitness),
  /// AND has complete Step 1 & Step 2 mandatory information. Never treats the
  /// aggregate [isDocumentsVerified] flag alone as proof of completeness.
  bool get isVerifiedListing {
    if (isDemo) return false;
    final String rawApproval = (approvalStatus ?? '').trim().toLowerCase();
    final String rawVerification =
        (verificationStatus ?? '').trim().toLowerCase();
    if (_blockedDiscoveryStates.contains(rawApproval) ||
        _blockedDiscoveryStates.contains(rawVerification)) {
      return false;
    }
    if (rawApproval.isNotEmpty && rawApproval != 'approved') {
      return false;
    }
    return isDocumentsVerified &&
        rcVerified &&
        insuranceVerified &&
        fitnessVerified &&
        hasCompleteMandatoryInfo;
  }

  /// Returns `true` only when a raw vehicle record is eligible for Customer
  /// discovery: never pending, under review, paused, draft, unverified, or
  /// rejected; any listing claiming approved/verified status (or when
  /// [requireExplicitApproval] is `true`) must pass full completeness &
  /// individual RC/Insurance/Fitness verification checks.
  static bool isCustomerDiscoverableMap(
    Map<String, dynamic> map, {
    bool requireExplicitApproval = false,
  }) {
    final String rawApproval =
        (map['status'] ?? map['approval_status'] ?? map['approvalStatus'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
    final String rawVerification =
        (map['verification_status'] ??
                map['verificationStatus'] ??
                map['verification_badge'] ??
                map['verificationBadge'] ??
                '')
            .toString()
            .trim()
            .toLowerCase();

    if (_blockedDiscoveryStates.contains(rawApproval) ||
        _blockedDiscoveryStates.contains(rawVerification)) {
      return false;
    }

    if (map['isDemo'] == true) {
      return true;
    }

    final Object? rawVerifiedFlag =
        map['isDocumentsVerified'] ?? map['is_documents_verified'];
    if (rawVerifiedFlag == false) {
      return false;
    }

    final bool hasVerifiedDocs =
        rawVerifiedFlag == true ||
        rawVerification == 'verified' ||
        rawVerification == 'verified documents';
    final bool hasApprovedStatus = rawApproval == 'approved';

    if (requireExplicitApproval) {
      return hasApprovedStatus &&
          hasVerifiedDocs &&
          CustomerVehicleModel.fromMap(map).isVerifiedListing;
    }
    if (rawApproval.isNotEmpty) {
      return hasApprovedStatus &&
          hasVerifiedDocs &&
          CustomerVehicleModel.fromMap(map).isVerifiedListing;
    }
    if (rawVerification.isNotEmpty || rawVerifiedFlag != null) {
      return hasVerifiedDocs && CustomerVehicleModel.fromMap(map).isVerifiedListing;
    }
    return true;
  }

  /// Whether this typed model represents an eligible Customer discovery entry.
  bool get isCustomerDiscoverable {
    final String rawApproval = (approvalStatus ?? '').trim().toLowerCase();
    final String rawVerification =
        (verificationStatus ?? '').trim().toLowerCase();
    if (_blockedDiscoveryStates.contains(rawApproval) ||
        _blockedDiscoveryStates.contains(rawVerification)) {
      return false;
    }
    if (isDemo) return true;
    return isVerifiedListing;
  }

  /// Resolves AC availability strictly from explicit flags, AC Facility Type,
  /// or AC items present inside [amenities], returning `null` if unknown.
  bool? get effectiveHasAc {
    if (hasAc != null) return hasAc;
    final bool containsAc = amenities.any((a) {
      final lower = a.trim().toLowerCase();
      return lower == 'ac' || lower == 'air conditioned';
    });
    if (containsAc) return true;
    if (acFacilityType != null) return true;
    if (hasExplicitAmenities) return false;
    return null;
  }

  /// Determines whether [pathOrUrl] points to a network URL, asset, or local file.
  static CustomerVehiclePhotoSourceType photoSourceType(String pathOrUrl) {
    final lower = pathOrUrl.trim().toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return CustomerVehiclePhotoSourceType.network;
    }
    if (lower.startsWith('assets/')) {
      return CustomerVehiclePhotoSourceType.asset;
    }
    return CustomerVehiclePhotoSourceType.file;
  }

  /// Builds an image widget matching the source type of [pathOrUrl].
  static Widget buildPhotoWidget(
    String pathOrUrl, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget Function()? errorBuilder,
  }) {
    final Widget Function() fallback = errorBuilder ??
        () => Container(
              width: width,
              height: height,
              color: const Color(0xFFF1F5F9),
              child: const Center(
                child: Icon(
                  Icons.directions_bus_rounded,
                  color: Color(0xFF00BDD6),
                  size: 40,
                ),
              ),
            );

    switch (photoSourceType(pathOrUrl)) {
      case CustomerVehiclePhotoSourceType.network:
        final Uri? parsedUri = Uri.tryParse(pathOrUrl.trim());
        if (parsedUri == null ||
            (parsedUri.scheme != 'http' && parsedUri.scheme != 'https') ||
            parsedUri.host.isEmpty) {
          return fallback();
        }
        return Image.network(
          pathOrUrl.trim(),
          width: width,
          height: height,
          fit: fit,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              key: const ValueKey('network_image_loading_placeholder'),
              width: width,
              height: height,
              color: const Color(0xFFF1F5F9),
              child: const Center(
                child: Icon(
                  Icons.image_outlined,
                  size: 28,
                  color: Color(0xFF94A3B8),
                ),
              ),
            );
          },
          errorBuilder: (_, error, stackTrace) => fallback(),
        );
      case CustomerVehiclePhotoSourceType.asset:
        return Image.asset(
          pathOrUrl,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, error, stackTrace) => fallback(),
        );
      case CustomerVehiclePhotoSourceType.file:
        return Image.file(
          File(pathOrUrl),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, error, stackTrace) => fallback(),
        );
    }
  }

  /// Converts a Home/Catalog/Demo vehicle map into a [CustomerVehicleModel]
  /// without fabricating missing specifications.
  factory CustomerVehicleModel.fromMap(Map<String, dynamic> map) {
    final List<String> parsedAmenities = _parseStringList(map['amenities']);
    final bool hasAmenitiesList = map['amenities'] is List;
    final List<String> additional = _parseStringList(
      map['additionalPhotos'] ?? map['additional_photos'],
    );
    final List<String> serviceAreas = _parseStringList(
      map['serviceAreas'] ??
          map['service_areas'] ??
          map['serviceDistricts'] ??
          map['service_districts'],
    );
    final List<String> tripTypes = _parseStringList(
      map['tripTypes'] ?? map['trip_types'],
    );
    final List<String> suitableFor = _parseStringList(
      map['suitableFor'] ?? map['suitable_for'],
    );

    final rawFeatures = map['features'];
    final List<Map<String, String>> featuresList = rawFeatures is List
        ? rawFeatures
            .whereType<Map>()
            .map(
              (f) => f.map(
                (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
              ),
            )
            .toList(growable: false)
        : const <Map<String, String>>[];

    final rawTags = map['tags'];
    final List<Map<String, String>> tagsList = rawTags is List
        ? rawTags
            .whereType<Map>()
            .map(
              (t) => t.map(
                (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
              ),
            )
            .toList(growable: false)
        : const <Map<String, String>>[];

    final String? exterior = _cleanOptionalString(
      (map['exteriorPhoto'] ?? map['exterior_photo'] ?? map['image'])
          ?.toString(),
    );
    final String? interior = _cleanOptionalString(
      (map['interiorPhoto'] ?? map['interior_photo'])?.toString(),
    );
    final String? rawAcFacility = _cleanOptionalString(
      (map['acFacilityType'] ?? map['ac_facility_type'])?.toString(),
    );
    final String? customAcFacility = _cleanOptionalString(
      (map['customAcFacilityType'] ??
              map['custom_ac_facility_type'] ??
              map['otherAcFacilityType'] ??
              map['other_ac_facility_type'])
          ?.toString(),
    );
    final String? resolvedAcFacility =
        rawAcFacility != null &&
            rawAcFacility.toLowerCase() == 'other' &&
            customAcFacility != null
        ? customAcFacility
        : rawAcFacility;

    final bool resolvedIsDocumentsVerified =
        map['isDemo'] != true &&
        !_blockedDiscoveryStates.contains(
          (map['status'] ??
                  map['approval_status'] ??
                  map['approvalStatus'] ??
                  '')
              .toString()
              .trim()
              .toLowerCase(),
        ) &&
        !_blockedDiscoveryStates.contains(
          (map['verification_status'] ??
                  map['verificationStatus'] ??
                  map['verification_badge'] ??
                  map['verificationBadge'] ??
                  '')
              .toString()
              .trim()
              .toLowerCase(),
        ) &&
        (map['isDocumentsVerified'] == true ||
            map['is_documents_verified'] == true ||
            map['verification_status']?.toString().trim().toLowerCase() ==
                'verified' ||
            map['verification_badge']?.toString().trim().toLowerCase() ==
                'verified documents');

    bool resolveDocFlag(List<String> keys) {
      if (!resolvedIsDocumentsVerified) return false;
      for (final key in keys) {
        final raw = map[key];
        if (raw is bool) return raw;
        if (raw is String) {
          final normalized = raw.trim().toLowerCase();
          if (normalized == 'true' || normalized == 'verified') return true;
          if (normalized == 'false' ||
              normalized == 'pending' ||
              normalized == 'rejected' ||
              normalized == 'unverified') {
            return false;
          }
        }
      }
      return resolvedIsDocumentsVerified;
    }

    return CustomerVehicleModel(
      vehicleId: _cleanOptionalString(
        (map['vehicle_id'] ?? map['id'])?.toString(),
      ),
      vehicleName:
          (map['vehicleName'] ?? map['vehicle_name'] ?? map['title'] ?? '')
              .toString()
              .trim(),
      vehicleType: _cleanOptionalString(
        (map['ownerVehicleType'] ??
                map['vehicle_type'] ??
                map['vehicleType'] ??
                map['category'])
            ?.toString(),
      ),
      category: _cleanOptionalString(
        (map['category'] ??
                map['ownerVehicleType'] ??
                map['vehicle_type'] ??
                map['vehicleType'])
            ?.toString(),
      ),
      regNumber: _cleanOptionalString(
        (map['regNumber'] ?? map['reg_number'])?.toString(),
      ),
      seatingCapacity: _parseOptionalInt(
        map['seatingCapacity'] ?? map['seating_capacity'],
      ),
      mfgYear: _parseOptionalInt(map['mfgYear'] ?? map['mfg_year']),
      luggageSpace: _cleanOptionalString(
        (map['luggageSpace'] ?? map['luggage_space'])?.toString(),
      ),
      fuelType: _cleanOptionalString(
        (map['fuelType'] ?? map['fuel_type'])?.toString(),
      ),
      seatingConfiguration: _cleanOptionalString(
        (map['seatingConfiguration'] ??
                map['seating_configuration'] ??
                map['sleeperType'])
            ?.toString(),
      ),
      seatingLayout: _cleanOptionalString(
        (map['seatingLayout'] ?? map['seating_layout'])?.toString(),
      ),
      hasAc: map['hasAc'] is bool
          ? map['hasAc'] as bool
          : (map['has_ac'] is bool ? map['has_ac'] as bool : null),
      acFacilityType: resolvedAcFacility,
      amenities: parsedAmenities,
      hasExplicitAmenities: hasAmenitiesList,
      exteriorPhoto: exterior,
      interiorPhoto: interior,
      additionalPhotos: additional,
      hasExplicitGallery: map.containsKey('exteriorPhoto') ||
          map.containsKey('exterior_photo') ||
          map.containsKey('interiorPhoto') ||
          map.containsKey('interior_photo') ||
          map.containsKey('additionalPhotos') ||
          map.containsKey('additional_photos') ||
          exterior != null,
      serviceAreas: serviceAreas,
      tripTypes: tripTypes,
      rating: _cleanOptionalString(map['rating']?.toString()),
      reviews: _cleanOptionalString(map['reviews']?.toString()),
      description: _cleanOptionalString(
        (map['description'] ?? map['subtitle'])?.toString(),
      ),
      priceText: _cleanOptionalString(
        (map['priceText'] ?? map['price_text'])?.toString(),
      ),
      isDemo: map['isDemo'] == true,
      approvalStatus: _cleanOptionalString(
        (map['status'] ?? map['approval_status'] ?? map['approvalStatus'])
            ?.toString(),
      ),
      verificationStatus: _cleanOptionalString(
        (map['verification_status'] ??
                map['verificationStatus'] ??
                map['verification_badge'] ??
                map['verificationBadge'])
            ?.toString(),
      ),
      isDocumentsVerified: resolvedIsDocumentsVerified,
      rcVerified: resolveDocFlag(const <String>[
        'rcVerified',
        'rc_verified',
        'isRcVerified',
        'is_rc_verified',
      ]),
      insuranceVerified: resolveDocFlag(const <String>[
        'insuranceVerified',
        'insurance_verified',
        'isInsuranceVerified',
        'is_insurance_verified',
      ]),
      fitnessVerified: resolveDocFlag(const <String>[
        'fitnessVerified',
        'fitness_verified',
        'isFitnessVerified',
        'is_fitness_verified',
        'fcVerified',
        'fc_verified',
      ]),
      featureIcon: _cleanOptionalString(map['featureIcon']?.toString()),
      feature: _cleanOptionalString(map['feature']?.toString()),
      features: featuresList,
      tags: tagsList,
      suitableFor: suitableFor,
    );
  }

  /// Creates a [CustomerVehicleModel] directly from an [OwnerListingPreviewData]
  /// instance so Owner Step 1–2 fields align 1:1 with Customer display.
  factory CustomerVehicleModel.fromOwnerPreview(
    OwnerListingPreviewData preview,
  ) {
    final String? mappedCategory = preview.vehicleType != null
        ? OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
            preview.vehicleType!,
          )
        : null;
    final String? reviewsText = preview.reviewCount != null
        ? '(${preview.reviewCount} reviews)'
        : null;

    return CustomerVehicleModel(
      vehicleName: preview.vehicleName ?? '',
      vehicleType: preview.vehicleType,
      category: mappedCategory ?? preview.vehicleType,
      regNumber: preview.regNumber,
      seatingCapacity: preview.seatingCapacity,
      mfgYear: preview.mfgYear,
      luggageSpace: preview.luggageSpace ??
          (preview.displayAmenities
                  .any((a) => a.trim().toLowerCase() == 'luggage space')
              ? 'Yes'
              : null),
      fuelType: preview.fuelType,
      seatingConfiguration: preview.sleeperType,
      seatingLayout: preview.seatingLayout,
      hasAc: preview.hasAcAmenity
          ? true
          : (preview.acType?.trim().toLowerCase() == 'non-ac' ? false : null),
      acFacilityType: preview.hasAcAmenity ? preview.acFacilityType : null,
      amenities: preview.displayAmenities
          .where((a) {
            final lower = a.trim().toLowerCase();
            return lower != 'others' && lower != 'luggage';
          })
          .toList(growable: false),
      hasExplicitAmenities: true,
      exteriorPhoto: preview.exteriorPhoto?.pathOrUrl,
      interiorPhoto: preview.interiorPhoto?.pathOrUrl,
      additionalPhotos: preview.additionalPhotos
          .map((photo) => photo.pathOrUrl)
          .toList(growable: false),
      hasExplicitGallery: true,
      serviceAreas: preview.serviceAreas.isNotEmpty
          ? preview.serviceAreas
          : ((preview.baseCity != null && preview.baseCity!.trim().isNotEmpty)
              ? <String>[preview.baseCity!.trim()]
              : const <String>[]),
      tripTypes: preview.selectedTripTypes,
      rating: preview.rating?.toStringAsFixed(1),
      reviews: reviewsText,
      description: preview.description,
      priceText: preview.priceText,
      isDemo: false,
      isDocumentsVerified: false,
      rcVerified: false,
      insuranceVerified: false,
      fitnessVerified: false,
      suitableFor: preview.suitableFor ?? const <String>[],
    );
  }

  /// Creates an updated copy while keeping normalization and verification invariants intact.
  CustomerVehicleModel copyWith({
    String? vehicleId,
    String? vehicleName,
    String? vehicleType,
    String? category,
    String? regNumber,
    int? seatingCapacity,
    int? mfgYear,
    String? luggageSpace,
    String? fuelType,
    String? seatingConfiguration,
    String? seatingLayout,
    bool? hasAc,
    String? acFacilityType,
    List<String>? amenities,
    String? exteriorPhoto,
    String? interiorPhoto,
    List<String>? additionalPhotos,
    List<String>? serviceAreas,
    List<String>? tripTypes,
    String? rating,
    String? reviews,
    String? description,
    String? priceText,
    bool? isDemo,
    bool? isDocumentsVerified,
    bool? rcVerified,
    bool? insuranceVerified,
    bool? fitnessVerified,
    String? approvalStatus,
    String? verificationStatus,
    String? featureIcon,
    String? feature,
    List<Map<String, String>>? features,
    List<Map<String, String>>? tags,
    List<String>? suitableFor,
    bool? hasExplicitAmenities,
    bool? hasExplicitGallery,
  }) {
    return CustomerVehicleModel(
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      vehicleType: vehicleType ?? this.vehicleType,
      category: category ?? this.category,
      regNumber: regNumber ?? this.regNumber,
      seatingCapacity: seatingCapacity ?? this.seatingCapacity,
      mfgYear: mfgYear ?? this.mfgYear,
      luggageSpace: luggageSpace ?? this.luggageSpace,
      fuelType: fuelType ?? this.fuelType,
      seatingConfiguration: seatingConfiguration ?? this.seatingConfiguration,
      seatingLayout: seatingLayout ?? this.seatingLayout,
      hasAc: hasAc ?? this.hasAc,
      acFacilityType: acFacilityType ?? this.acFacilityType,
      amenities: amenities ?? this.amenities,
      exteriorPhoto: exteriorPhoto ?? this.exteriorPhoto,
      interiorPhoto: interiorPhoto ?? this.interiorPhoto,
      additionalPhotos: additionalPhotos ?? this.additionalPhotos,
      serviceAreas: serviceAreas ?? this.serviceAreas,
      tripTypes: tripTypes ?? this.tripTypes,
      rating: rating ?? this.rating,
      reviews: reviews ?? this.reviews,
      description: description ?? this.description,
      priceText: priceText ?? this.priceText,
      isDemo: isDemo ?? this.isDemo,
      isDocumentsVerified: isDocumentsVerified ?? this.isDocumentsVerified,
      rcVerified: rcVerified ?? this.rcVerified,
      insuranceVerified: insuranceVerified ?? this.insuranceVerified,
      fitnessVerified: fitnessVerified ?? this.fitnessVerified,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      featureIcon: featureIcon ?? this.featureIcon,
      feature: feature ?? this.feature,
      features: features ?? this.features,
      tags: tags ?? this.tags,
      suitableFor: suitableFor ?? this.suitableFor,
      hasExplicitAmenities: hasExplicitAmenities ?? this.hasExplicitAmenities,
      hasExplicitGallery: hasExplicitGallery ?? this.hasExplicitGallery,
    );
  }

  /// Serializes public Customer vehicle fields (never private document paths/bytes/URLs).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (vehicleId != null) 'vehicle_id': vehicleId,
      'title': vehicleName,
      'vehicleName': vehicleName,
      if (vehicleType != null) 'ownerVehicleType': vehicleType,
      if (category != null) 'category': category,
      if (regNumber != null) 'regNumber': regNumber,
      if (seatingCapacity != null) 'seatingCapacity': seatingCapacity,
      if (mfgYear != null) 'mfgYear': mfgYear,
      if (luggageSpace != null) 'luggageSpace': luggageSpace,
      if (fuelType != null) 'fuelType': fuelType,
      if (seatingConfiguration != null)
        'seatingConfiguration': seatingConfiguration,
      if (seatingLayout != null) 'seatingLayout': seatingLayout,
      if (hasAc != null) 'hasAc': hasAc,
      if (acFacilityType != null) 'acFacilityType': acFacilityType,
      if (hasExplicitAmenities) 'amenities': amenities,
      if (exteriorPhoto != null) 'exteriorPhoto': exteriorPhoto,
      if (interiorPhoto != null) 'interiorPhoto': interiorPhoto,
      if (additionalPhotos.isNotEmpty) 'additionalPhotos': additionalPhotos,
      if (serviceAreas.isNotEmpty) 'serviceAreas': serviceAreas,
      if (tripTypes.isNotEmpty) 'tripTypes': tripTypes,
      if (rating != null) 'rating': rating,
      if (reviews != null) 'reviews': reviews,
      if (description != null) 'description': description,
      if (priceText != null) 'priceText': priceText,
      'isDemo': isDemo,
      'isDocumentsVerified': isDocumentsVerified,
      'rcVerified': rcVerified,
      'insuranceVerified': insuranceVerified,
      'fitnessVerified': fitnessVerified,
      if (approvalStatus != null) 'status': approvalStatus,
      if (verificationStatus != null)
        'verification_status': verificationStatus,
      if (featureIcon != null) 'featureIcon': featureIcon,
      if (feature != null) 'feature': feature,
      if (features.isNotEmpty) 'features': features,
      if (tags.isNotEmpty) 'tags': tags,
      if (suitableFor.isNotEmpty) 'suitableFor': suitableFor,
    };
  }

  static String? _cleanOptionalString(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _normalizeLuggageSpace(String? value) {
    final cleaned = _cleanOptionalString(value);
    if (cleaned == null) return null;
    switch (cleaned.toLowerCase()) {
      case 'yes':
        return 'Yes';
      case 'no':
        return 'No';
      default:
        return cleaned;
    }
  }

  static int? _parseOptionalInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) {
      final match = RegExp(r'\d+').firstMatch(raw.trim());
      if (match != null) return int.tryParse(match.group(0)!);
    }
    return null;
  }

  static List<String> _parseStringList(Object? raw) {
    if (raw is! List) return const <String>[];
    return _dedupeStrings(raw.whereType<Object>().map((e) => e.toString()));
  }

  static List<String> _dedupeStrings(Iterable<String> items) {
    final seen = <String>{};
    final result = <String>[];
    for (final raw in items) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (seen.add(trimmed.toLowerCase())) {
        result.add(trimmed);
      }
    }
    return List<String>.unmodifiable(result);
  }
}
