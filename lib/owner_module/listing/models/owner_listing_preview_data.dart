import 'package:flutter/foundation.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';

/// Source kind for a listing photo so local files, bundled assets, and future
/// network URLs render through a single image abstraction.
enum OwnerListingPhotoSourceType { asset, file, network }

/// Immutable photo descriptor for an Owner vehicle listing preview.
@immutable
class OwnerListingPhoto {
  final String label;
  final String pathOrUrl;

  const OwnerListingPhoto({
    required this.label,
    required this.pathOrUrl,
  });

  OwnerListingPhotoSourceType get sourceType {
    final lower = pathOrUrl.trim().toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return OwnerListingPhotoSourceType.network;
    }
    if (lower.startsWith('assets/')) {
      return OwnerListingPhotoSourceType.asset;
    }
    return OwnerListingPhotoSourceType.file;
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is OwnerListingPhoto &&
            other.label == label &&
            other.pathOrUrl == pathOrUrl);
  }

  @override
  int get hashCode => Object.hash(label, pathOrUrl);
}

/// Immutable read-only document entry shown in the Owner Listing Preview.
@immutable
class OwnerListingPreviewDocument {
  final String docKey;
  final String title;
  final bool isUploaded;
  final VehicleDocumentFile? documentFile;
  final String? fileUrl;
  final String? statusLabel;

  const OwnerListingPreviewDocument({
    required this.docKey,
    required this.title,
    required this.isUploaded,
    this.documentFile,
    this.fileUrl,
    this.statusLabel,
  });

  String get displayStatus {
    if (statusLabel != null && statusLabel!.trim().isNotEmpty) {
      return statusLabel!.trim();
    }
    return isUploaded ? 'Uploaded' : 'Not uploaded';
  }
}

/// Immutable presentation data for [OwnerListingPreviewScreen].
///
/// Built locally from [OwnerVehicleListingProvider] and the listing screen's
/// text controllers today, and structured so a future `preview_listing` API
/// response can populate this exact model without changing the Preview UI.
@immutable
class OwnerListingPreviewData {
  static const List<String> coreAmenityKeys = <String>[
    'AC',
    'Reclining',
    'Music',
    'TV',
    'Wi-Fi',
    'Charging',
  ];

  static const Map<String, String> documentTitles = <String, String>{
    'rc': 'Registration Certificate (RC)',
    'insurance': 'Insurance Certificate',
    'fitness': 'Fitness Certificate',
    'permit': 'Permit',
    'puc': 'PUC Certificate',
  };

  // Step 1 – Vehicle Details
  final String? vehicleType;
  final String? vehicleName;
  final String? regNumber;
  final String? seatingCapacityText;
  final int? seatingCapacity;
  final String? mfgYearText;
  final int? mfgYear;
  final String? luggageSpace;

  // Step 2 – Services & Photos
  final OwnerListingPhoto? exteriorPhoto;
  final OwnerListingPhoto? interiorPhoto;
  final List<OwnerListingPhoto> additionalPhotos;
  final List<String> selectedAmenities;
  final List<String> otherAmenities;
  final List<String> serviceAreas;
  final List<String> selectedTripTypes;

  // Step 3 – Documents & Confirmation
  final Map<String, OwnerListingPreviewDocument> documents;
  final bool confirmedAccuracy;

  // Optional future API-provided fields (never fabricated locally)
  final String? priceText;
  final String? description;
  final String? seatingLayout;
  final String? sleeperType;
  final String? fuelType;
  final String? acFacilityType;
  final String? verificationStatus;
  final double? rating;
  final int? reviewCount;
  final List<String>? suitableFor;

  const OwnerListingPreviewData({
    this.vehicleType,
    this.vehicleName,
    this.regNumber,
    this.seatingCapacityText,
    this.seatingCapacity,
    this.mfgYearText,
    this.mfgYear,
    this.luggageSpace,
    this.exteriorPhoto,
    this.interiorPhoto,
    this.additionalPhotos = const <OwnerListingPhoto>[],
    this.selectedAmenities = const <String>[],
    this.otherAmenities = const <String>[],
    this.serviceAreas = const <String>[],
    this.selectedTripTypes = const <String>[],
    this.documents = const <String, OwnerListingPreviewDocument>{},
    this.confirmedAccuracy = false,
    this.priceText,
    this.description,
    this.seatingLayout,
    this.sleeperType,
    this.fuelType,
    this.acFacilityType,
    this.verificationStatus,
    this.rating,
    this.reviewCount,
    this.suitableFor,
  });

  /// All photos ordered with Exterior first, followed by Interior and Additional photos.
  List<OwnerListingPhoto> get allPhotos => <OwnerListingPhoto>[
        ?exteriorPhoto,
        ?interiorPhoto,
        ...additionalPhotos,
      ];

  /// Non-primary photos for the horizontal thumbnail gallery.
  List<OwnerListingPhoto> get galleryThumbnails {
    final primary = primaryPhoto;
    return allPhotos.where((photo) => !identical(photo, primary)).toList();
  }

  /// Primary hero photo: uploaded Exterior photo first, falling back to the
  /// first uploaded photo only when an exterior photo is absent.
  OwnerListingPhoto? get primaryPhoto {
    if (exteriorPhoto != null) return exteriorPhoto;
    if (interiorPhoto != null) return interiorPhoto;
    if (additionalPhotos.isNotEmpty) return additionalPhotos.first;
    return null;
  }

  /// Combined amenities to render, omitting markers (`Others`, `Luggage`) and
  /// suppressing case-insensitive duplicates while preserving selection order.
  List<String> get displayAmenities {
    final seen = <String>{};
    final combined = <String>[];
    for (final raw in <String>[...selectedAmenities, ...otherAmenities]) {
      final trimmed = raw.trim();
      final lower = trimmed.toLowerCase();
      if (trimmed.isEmpty || lower == 'others' || lower == 'luggage') {
        continue;
      }
      if (seen.add(lower)) {
        combined.add(trimmed);
      }
    }
    return List<String>.unmodifiable(combined);
  }

  bool get hasAcAmenity =>
      displayAmenities.any((a) => a.trim().toLowerCase() == 'ac');

  /// Constructs preview data cleanly from the current local listing state
  /// without mutating [provider] or inventing defaults for unentered fields.
  factory OwnerListingPreviewData.fromListingState(
    OwnerVehicleListingProvider provider, {
    required String vehicleName,
    required String regNumber,
  }) {
    final trimmedType = provider.vehicleType.trim();
    final String? normalizedType =
        (trimmedType.isEmpty || trimmedType == 'Select Vehicle')
            ? null
            : trimmedType;

    final trimmedName = vehicleName.trim();
    final String? normalizedName = trimmedName.isEmpty ? null : trimmedName;

    final trimmedReg = regNumber.trim();
    final String? normalizedReg =
        trimmedReg.isEmpty ? null : trimmedReg.toUpperCase();

    final trimmedSeats = provider.seatingCapacity.trim();
    final String? normalizedSeats =
        trimmedSeats.isEmpty ? null : trimmedSeats;

    final trimmedYear = provider.mfgYear.trim();
    final String? normalizedYear = trimmedYear.isEmpty ? null : trimmedYear;

    final trimmedLuggage = provider.luggageSpace.trim();
    final String? normalizedLuggageKey = provider.normalizedLuggageSpace;
    final String? normalizedLuggage = normalizedLuggageKey == 'yes'
        ? 'Yes'
        : (normalizedLuggageKey == 'no'
            ? 'No'
            : (trimmedLuggage.isEmpty ? null : trimmedLuggage));

    final String resolvedFuel = provider.resolvedFuelType;
    final String resolvedConfig = provider.resolvedSeatingConfiguration;
    final String resolvedLayout = provider.seatingLayout.trim();
    final String resolvedAcFacility = provider.resolvedAcFacilityType;

    OwnerListingPhoto? exterior;
    OwnerListingPhoto? interior;
    final List<OwnerListingPhoto> additional = <OwnerListingPhoto>[];

    for (final raw in provider.photos) {
      final path = (raw['path'] ?? '').trim();
      if (path.isEmpty) continue;
      final label = (raw['label'] ?? '').trim();
      final photo = OwnerListingPhoto(
        label: label.isEmpty ? 'Photo' : label,
        pathOrUrl: path,
      );
      final slot = OwnerVehicleListingProvider.slotForPhoto(raw);
      if (slot == OwnerVehicleListingProvider.exteriorPhotoSlot &&
          exterior == null) {
        exterior = photo;
      } else if (slot == OwnerVehicleListingProvider.interiorPhotoSlot &&
          interior == null) {
        interior = photo;
      } else {
        additional.add(photo);
      }
    }

    final List<String> coreSelected = <String>[];
    final List<String> extraSelected = <String>[];
    final Set<String> seenAmenities = <String>{};
    for (final amenity in provider.selectedAmenities) {
      final trimmed = amenity.trim();
      final lower = trimmed.toLowerCase();
      if (trimmed.isEmpty || lower == 'others' || lower == 'luggage') continue;
      if (!seenAmenities.add(lower)) continue;
      if (coreAmenityKeys.contains(trimmed)) {
        coreSelected.add(trimmed);
      } else {
        extraSelected.add(trimmed);
      }
    }

    final Map<String, OwnerListingPreviewDocument> docs =
        <String, OwnerListingPreviewDocument>{};
    for (final entry in documentTitles.entries) {
      final key = entry.key;
      final selectedFile = provider.getSelectedDocument(key);
      final bool uploaded = provider.uploadedDocuments.contains(key);
      docs[key] = OwnerListingPreviewDocument(
        docKey: key,
        title: entry.value,
        isUploaded: uploaded,
        documentFile: selectedFile,
        statusLabel: uploaded ? 'Uploaded' : 'Not uploaded',
      );
    }

    return OwnerListingPreviewData(
      vehicleType: normalizedType,
      vehicleName: normalizedName,
      regNumber: normalizedReg,
      seatingCapacityText: normalizedSeats,
      seatingCapacity: provider.seatingCapacityInt,
      mfgYearText: normalizedYear,
      mfgYear: provider.mfgYearInt,
      luggageSpace: normalizedLuggage,
      exteriorPhoto: exterior,
      interiorPhoto: interior,
      additionalPhotos: List<OwnerListingPhoto>.unmodifiable(additional),
      selectedAmenities: List<String>.unmodifiable(coreSelected),
      otherAmenities: List<String>.unmodifiable(extraSelected),
      serviceAreas: List<String>.unmodifiable(
        () {
          final seenAreas = <String>{};
          final uniqueAreas = <String>[];
          for (final rawArea in provider.serviceDistricts) {
            final cleaned = OwnerVehicleListingProvider.normalizeServiceAreaLabel(
              rawArea,
            );
            if (cleaned.isEmpty) continue;
            if (seenAreas.add(cleaned.toLowerCase())) {
              uniqueAreas.add(cleaned);
            }
          }
          return uniqueAreas;
        }(),
      ),
      selectedTripTypes: List<String>.unmodifiable(
        () {
          const canonicalOrder = <String>[
            'One Way',
            'Round Trip',
            'Local Trip',
            'Outstation',
          ];
          final cleaned = provider.selectedTripTypes
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList(growable: false);
          final ordered = <String>[
            ...canonicalOrder.where(cleaned.contains),
            ...cleaned.where((t) => !canonicalOrder.contains(t)),
          ];
          return ordered;
        }(),
      ),
      documents: Map<String, OwnerListingPreviewDocument>.unmodifiable(docs),
      confirmedAccuracy: provider.confirmedAccuracy,
      description: provider.normalizedVehicleDescription,
      fuelType: resolvedFuel.isEmpty ? null : resolvedFuel,
      sleeperType: resolvedConfig.isEmpty ? null : resolvedConfig,
      seatingLayout: resolvedLayout.isEmpty ? null : resolvedLayout,
      acFacilityType:
          resolvedAcFacility.isEmpty ? null : resolvedAcFacility,
      verificationStatus: 'Verification Pending',
    );
  }
}
