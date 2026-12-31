import 'package:flutter/foundation.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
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

/// Immutable presentation data for `OwnerListingPreviewScreen`.
///
/// Built locally from [OwnerVehicleListingProvider] and the listing screen's
/// text controllers today, and structured so a future API response can populate
/// this exact model without changing the Preview UI or breaking Customer mapping.
@immutable
class OwnerListingPreviewData {
  static const Map<String, String> listingDocumentTitles = <String, String>{
    'rc': 'Vehicle RC',
    'permit': 'Tourist Permit',
    'fitness': 'Fitness Certificate (FC)',
  };

  static const Map<String, String> documentTitles = <String, String>{
    'rc': 'Vehicle RC',
    'permit': 'Tourist Permit',
    'fitness': 'Fitness Certificate (FC)',
    'insurance': 'Insurance Certificate',
    'puc': 'PUC Certificate',
  };

  // Step 1 – Bus Details
  final String? vehicleType;
  final String? vehicleName;
  final String? regNumber;
  final String? seatingCapacityText;
  final int? seatingCapacity;
  final String? acType;
  final String? mfgYearText;
  final int? mfgYear;
  final String? luggageSpace;
  final String? baseCity;
  final String? state;
  final String? listingStatus;

  // Step 2 – Amenities & Photos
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

  // Additional display/optional fields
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
    this.acType,
    this.mfgYearText,
    this.mfgYear,
    this.luggageSpace,
    this.baseCity,
    this.state,
    this.listingStatus,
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

  OwnerListingPhoto? get coverPhoto => exteriorPhoto;
  List<OwnerListingPhoto> get galleryPhotos => <OwnerListingPhoto>[
        ?interiorPhoto,
        ...additionalPhotos,
      ];

  /// All photos ordered with Main Cover Photo first, followed by Gallery photos.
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

  /// Primary hero photo: Cover Photo first, falling back to first Gallery photo.
  OwnerListingPhoto? get primaryPhoto {
    if (exteriorPhoto != null) return exteriorPhoto;
    if (interiorPhoto != null) return interiorPhoto;
    if (additionalPhotos.isNotEmpty) return additionalPhotos.first;
    return null;
  }

  /// Combined amenities preserving order without duplicates.
  List<String> get displayAmenities {
    final seen = <String>{};
    final combined = <String>[];
    for (final raw in <String>[...selectedAmenities, ...otherAmenities]) {
      final trimmed = raw.trim();
      final lower = trimmed.toLowerCase();
      if (trimmed.isEmpty || lower == 'others') {
        continue;
      }
      if (seen.add(lower)) {
        combined.add(trimmed);
      }
    }
    return List<String>.unmodifiable(combined);
  }

  bool get hasAcAmenity =>
      (acType?.trim().toLowerCase() == 'ac') ||
      displayAmenities.any((a) => a.trim().toLowerCase() == 'ac');

  /// Constructs preview data cleanly from the current Owner listing state
  /// without mutating [provider] or fabricating defaults for unentered fields.
  factory OwnerListingPreviewData.fromListingState(
    OwnerVehicleListingProvider provider, {
    required String vehicleName,
    required String regNumber,
  }) {
    final trimmedCategory = provider.vehicleCategory.trim();
    final String? normalizedCategory =
        trimmedCategory.isEmpty ? null : trimmedCategory;

    final trimmedName = vehicleName.trim();
    final String? normalizedName = trimmedName.isEmpty ? null : trimmedName;

    final trimmedReg = regNumber.trim();
    final String? normalizedReg =
        trimmedReg.isEmpty ? null : trimmedReg.toUpperCase();

    final trimmedSeats = provider.seatingCapacity.trim();
    final String? normalizedSeats =
        trimmedSeats.isEmpty ? null : trimmedSeats;

    final trimmedAcType = provider.acType.trim();
    final String? normalizedAcType =
        trimmedAcType.isEmpty ? null : trimmedAcType;

    final trimmedYear = provider.mfgYear.trim();
    final String? normalizedYear = trimmedYear.isEmpty ? null : trimmedYear;

    final trimmedCity = provider.baseCity.trim();
    final String? normalizedCity = trimmedCity.isEmpty ? null : trimmedCity;

    final trimmedState = provider.state.trim();
    final String? normalizedState =
        trimmedState.isEmpty ? null : trimmedState;

    final trimmedStatus = provider.listingStatus.trim();
    final String normalizedStatus = trimmedStatus.isEmpty
        ? OwnerListingDropdownConfig.defaultListingStatus
        : trimmedStatus;

    final String trimmedPrice = provider.pricePerKm.trim();
    final String? normalizedPriceText =
        trimmedPrice.isEmpty ? null : '₹$trimmedPrice/km';

    final String resolvedFuel = provider.fuelType.trim();
    final String resolvedLayout = provider.seatingLayout.trim();

    OwnerListingPhoto? cover;
    final rawCover = provider.coverPhoto;
    if (rawCover != null && (rawCover['path'] ?? '').trim().isNotEmpty) {
      cover = OwnerListingPhoto(
        label: (rawCover['label'] ?? '').trim().isEmpty
            ? 'Cover Photo'
            : rawCover['label']!.trim(),
        pathOrUrl: rawCover['path']!.trim(),
      );
    }

    final List<OwnerListingPhoto> gallery = <OwnerListingPhoto>[];
    for (final raw in provider.galleryPhotos) {
      final path = (raw['path'] ?? '').trim();
      if (path.isEmpty) continue;
      final label = (raw['label'] ?? '').trim();
      gallery.add(
        OwnerListingPhoto(
          label: label.isEmpty ? 'Gallery' : label,
          pathOrUrl: path,
        ),
      );
    }

    final List<String> orderedAmenities = provider.orderedSelectedAmenities;

    final Map<String, OwnerListingPreviewDocument> docs =
        <String, OwnerListingPreviewDocument>{};
    for (final entry in listingDocumentTitles.entries) {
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
      vehicleType: normalizedCategory,
      vehicleName: normalizedName,
      regNumber: normalizedReg,
      seatingCapacityText: normalizedSeats,
      seatingCapacity: provider.seatingCapacityInt,
      acType: normalizedAcType,
      mfgYearText: normalizedYear,
      mfgYear: provider.mfgYearInt,
      baseCity: normalizedCity,
      state: normalizedState,
      listingStatus: normalizedStatus,
      exteriorPhoto: cover,
      additionalPhotos: List<OwnerListingPhoto>.unmodifiable(gallery),
      selectedAmenities: List<String>.unmodifiable(orderedAmenities),
      documents: Map<String, OwnerListingPreviewDocument>.unmodifiable(docs),
      confirmedAccuracy: provider.confirmedAccuracy,
      priceText: normalizedPriceText,
      description: provider.normalizedVehicleDescription,
      fuelType: resolvedFuel.isEmpty ? null : resolvedFuel,
      seatingLayout: resolvedLayout.isEmpty ? null : resolvedLayout,
      verificationStatus: 'Verification Pending',
    );
  }
}
