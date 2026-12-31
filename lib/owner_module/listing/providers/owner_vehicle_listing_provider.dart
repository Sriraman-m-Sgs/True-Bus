import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/bus_dropdown_list_response_model.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/models/bus_mutation_response_model.dart';
import 'package:true_travels/owner_module/listing/models/bus_status_toggle_response_model.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';

/// Result of a listing API insert/update submission attempt.
class BusSubmissionOutcome {
  final bool success;
  final bool unauthorized;
  final int? failingStep;
  final String message;
  final String? busId;

  const BusSubmissionOutcome({
    required this.success,
    this.unauthorized = false,
    this.failingStep,
    required this.message,
    this.busId,
  });
}

/// Represents a validated document file selected for an Owner vehicle listing.
class VehicleDocumentFile {
  final String docKey;
  final String fileName;
  final String extension;
  final String? filePath;
  final Uint8List? bytes;
  final int fileSizeBytes;

  const VehicleDocumentFile({
    required this.docKey,
    required this.fileName,
    required this.extension,
    this.filePath,
    this.bytes,
    required this.fileSizeBytes,
  });

  bool get isPdf => extension == 'pdf';
  bool get isImage =>
      extension == 'jpg' ||
      extension == 'jpeg' ||
      extension == 'png' ||
      extension == 'webp';

  String get formattedSize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    }
    final kb = fileSizeBytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(0)} KB';
    }
    final mb = fileSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(2)} MB';
  }
}

/// Manages Owner vehicle listing flow state aligned with the TRUE BUS website
/// (`true-bus.in/add_bus.php`) and Bus Insert API (`2512`) contract, plus
/// workspace listing/enquiry actions.
class OwnerVehicleListingProvider extends ChangeNotifier {
  static List<String> get vehicleCategoryOptions =>
      OwnerListingDropdownConfig.vehicleCategoryOptions;

  static List<String> get acTypeOptions =>
      OwnerListingDropdownConfig.acTypeOptions;

  static List<String> get seatingLayoutOptions =>
      OwnerListingDropdownConfig.seatingLayoutOptions;

  static List<String> get fuelTypeOptions =>
      OwnerListingDropdownConfig.fuelTypeOptions;

  static List<String> get amenityOptions =>
      OwnerListingDropdownConfig.amenitiesOptions;

  static List<String> get listingStatusOptions =>
      OwnerListingDropdownConfig.listingStatusOptions;

  /// Default State pre-filled for new bus listings (editable by the Owner).
  static const String defaultState = 'Tamil Nadu';

  /// Confirmed mapping from Owner Vehicle Category values (and legacy labels)
  /// to Traveller-facing category names.
  static const Map<String, String> ownerToTravellerCategoryMap = {
    'Tourist Bus': 'Bus',
    'Tempo Traveller': 'Tempo Traveller',
    'Mini Bus': 'Bus',
    'Luxury Van': 'Van',
    'Sleeper Coach': 'Bus',
    'Luxury Bus': 'Bus',
    'Traveler': 'Tempo Traveller',
    'Coach Van': 'Van',
    'Urbania': 'Urbania',
  };

  /// Maps an Owner vehicle category (including legacy values) to the
  /// corresponding Traveller display category, or `null` if unknown.
  static String? mapOwnerVehicleTypeToTravellerCategory(String rawType) {
    final trimmed = rawType.trim();
    if (trimmed.isEmpty) return null;
    for (final entry in ownerToTravellerCategoryMap.entries) {
      if (entry.key.toLowerCase() == trimmed.toLowerCase()) {
        return entry.value;
      }
    }
    switch (trimmed.toLowerCase()) {
      case 'bus':
      case 'tour bus':
        return 'Bus';
      case 'van':
      case 'traveller van':
        return 'Van';
      default:
        return null;
    }
  }

  static const int minMfgYear = 2010;
  static const int maxCoverPhotos = 1;
  static const int maxGalleryPhotos = 36;
  static const String coverPhotoSlot = 'cover';
  static const String galleryPhotoSlot = 'gallery';

  static const Set<String> supportedDocumentKeys = {'rc', 'permit', 'fitness'};

  static const Map<String, String> backendFieldToUiKeyMap = {
    'bus_name': 'vehicle_name',
    'vehicle_name': 'vehicle_name',
    'bus_number': 'reg_number',
    'reg_number': 'reg_number',
    'category': 'vehicle_category',
    'vehicle_category': 'vehicle_category',
    'vehicle_type_id': 'vehicle_category',
    'vehicle_type': 'vehicle_category',
    'seats': 'seating_capacity',
    'seating_capacity': 'seating_capacity',
    'ac_type': 'ac_type',
    'seating_layout': 'seating_layout',
    'fuel_type': 'fuel_type',
    'price_per_km': 'price_per_km',
    'city': 'base_city',
    'base_city': 'base_city',
    'state': 'state',
    'year': 'mfg_year',
    'mfg_year': 'mfg_year',
    'description': 'description',
    'amenities': 'amenities',
    'cover_photo': 'photos',
    'gallery': 'photos',
    'photos': 'photos',
    'rc_doc': 'doc_rc',
    'rc': 'doc_rc',
    'permit_doc': 'doc_permit',
    'permit': 'doc_permit',
    'fc_doc': 'doc_fitness',
    'fitness': 'doc_fitness',
    'status': 'listing_status',
    'listing_status': 'listing_status',
  };

  // Clean empty initial state for a new bus listing (Listing Status defaults to Active).
  int _currentStep = 1;
  String _vehicleCategory = '';
  bool _hasEditedVehicleCategory = false;
  String _seatingCapacity = '';
  String _acType = '';
  String _seatingLayout = '';
  String _fuelType = '';
  String _pricePerKm = '';
  String _baseCity = '';
  String _state = defaultState;
  String _mfgYear = '';
  String _vehicleDescription = '';
  String _listingStatus = OwnerListingDropdownConfig.defaultListingStatus;

  final List<Map<String, String>> _photos = <Map<String, String>>[];
  final Set<String> _selectedAmenities = <String>{};
  bool _confirmedAccuracy = false;
  final Set<String> _uploadedDocuments = <String>{};
  final Map<String, String> _uploadedDocumentNames = <String, String>{};
  final Map<String, VehicleDocumentFile> _selectedDocuments =
      <String, VehicleDocumentFile>{};
  final Set<String> _locallyReplacedDocuments = <String>{};

  // API 2508 dropdown fetch state
  bool _isDropdownLoading = false;
  String? _dropdownError;
  Future<bool>? _dropdownLoadInFlight;

  // API 2512 / 2513 submission & edit state (kept strictly separate from mock local IDs)
  String? _lastCreatedBusId;
  String? _pendingStatusSyncBusId;
  String? _editingBusId;
  String? _editVehicleName;
  String? _editRegNumber;
  String? _submissionError;
  String? _lastSubmissionSuccessMessage;
  Map<String, String> _editBaseline = <String, String>{};

  // API 2516 Owner My Buses & API 2514 Bus Detail state
  List<BusSummaryItem> _myBuses = const <BusSummaryItem>[];
  int _myBusesCount = 0;
  bool _isMyBusesLoading = false;
  bool _isMyBusesRefreshing = false;
  String? _myBusesError;
  bool _myBusesUnauthorized = false;
  bool _hasLoadedMyBuses = false;
  Future<bool>? _myBusesInFlight;
  bool _isMyBusesInFlightForced = false;
  int _myBusesRequestEpoch = 0;

  bool _isBusDetailLoading = false;
  String? _busDetailError;
  BusDetailData? _loadedBusDetail;
  final Set<String> _togglingStatusBusIds = <String>{};
  final Set<String> _deletingBusIds = <String>{};
  // Button-click validation state (updated only on action button clicks)
  Set<String> _step1InvalidFields = <String>{};
  Map<String, String> _step1FieldErrors = <String, String>{};
  String? _step1ValidationError;

  Set<String> _step2InvalidFields = <String>{};
  Map<String, String> _step2FieldErrors = <String, String>{};
  String? _step2ValidationError;

  Set<String> _step3InvalidFields = <String>{};
  String? _step3ValidationError;

  bool _isSubmitting = false;

  int get currentStep => _currentStep;
  String get vehicleCategory => _vehicleCategory;
  String get vehicleType => _vehicleCategory;
  bool get hasEditedVehicleCategory => _hasEditedVehicleCategory;
  bool get hasEditedVehicleType => _hasEditedVehicleCategory;
  String? get mappedTravellerCategory =>
      mapOwnerVehicleTypeToTravellerCategory(_vehicleCategory);
  String get seatingCapacity => _seatingCapacity;
  String get acType => _acType;
  String get seatingLayout => _seatingLayout;
  String get fuelType => _fuelType;
  String get pricePerKm => _pricePerKm;
  String get baseCity => _baseCity;
  String get state => _state;
  String get mfgYear => _mfgYear;
  String get vehicleDescription => _vehicleDescription;
  String get listingStatus => _listingStatus;

  bool get isDropdownLoading => _isDropdownLoading;
  String? get dropdownError => _dropdownError;
  bool get hasLoadedRemoteDropdowns => OwnerListingDropdownConfig.hasRemoteOptions;

  String? get lastCreatedBusId => _lastCreatedBusId;
  String? get editingBusId => _editingBusId;
  String? get editVehicleName => _editVehicleName;
  String? get editRegNumber => _editRegNumber;
  bool get isEditMode =>
      _editingBusId != null && _editingBusId!.trim().isNotEmpty;
  String? get submissionError => _submissionError;
  String? get lastSubmissionSuccessMessage => _lastSubmissionSuccessMessage;

  List<BusSummaryItem> get myBuses => List<BusSummaryItem>.unmodifiable(_myBuses);
  int get myBusesCount => _myBusesCount;
  bool get isMyBusesLoading => _isMyBusesLoading;
  bool get isMyBusesRefreshing => _isMyBusesRefreshing;
  String? get myBusesError => _myBusesError;
  bool get myBusesUnauthorized => _myBusesUnauthorized;
  bool get hasLoadedMyBuses => _hasLoadedMyBuses;

  bool get isBusDetailLoading => _isBusDetailLoading;
  String? get busDetailError => _busDetailError;
  BusDetailData? get loadedBusDetail => _loadedBusDetail;
  bool isStatusToggleInProgress(String busId) =>
      _togglingStatusBusIds.contains(busId.trim());
  bool isDeleteInProgress(String busId) =>
      _deletingBusIds.contains(busId.trim());

  String? get selectedCategoryId => OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.vehicleCategoryEntries,
        _vehicleCategory,
      );
  String? get selectedAcTypeId => OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.acTypeEntries,
        _acType,
      );
  String? get selectedSeatingLayoutId =>
      OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.seatingLayoutEntries,
        _seatingLayout,
      );
  String? get selectedFuelTypeId => OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.fuelTypeEntries,
        _fuelType,
      );
  String? get selectedListingStatusId =>
      OwnerListingDropdownConfig.resolveBusStatusCode(_listingStatus);

  List<String> get selectedAmenityIds {
    final ids = <String>[];
    for (final label in orderedSelectedAmenities) {
      final id = OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.amenityEntries,
        label,
      );
      if (id != null) {
        ids.add(id);
      }
    }
    return List<String>.unmodifiable(ids);
  }

  String get selectedAmenitiesCsvIds => selectedAmenityIds.join(',');

  int? get seatingCapacityInt => parseSeatingCapacityInt(_seatingCapacity);
  double? get pricePerKmValue =>
      FormValidationHelper.parsePositiveDecimal(_pricePerKm);
  int? get mfgYearInt => parseMfgYearInt(_mfgYear);
  String? get normalizedVehicleDescription {
    final trimmed = _vehicleDescription.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Set<String> get step1InvalidFields => Set.unmodifiable(_step1InvalidFields);
  Map<String, String> get step1FieldErrors =>
      Map.unmodifiable(_step1FieldErrors);
  String? get step1ValidationError => _step1ValidationError;

  Set<String> get step2InvalidFields => Set.unmodifiable(_step2InvalidFields);
  Map<String, String> get step2FieldErrors =>
      Map.unmodifiable(_step2FieldErrors);
  String? get step2ValidationError => _step2ValidationError;

  Set<String> get step3InvalidFields => Set.unmodifiable(_step3InvalidFields);
  String? get step3ValidationError => _step3ValidationError;

  Map<String, String> get uploadedDocumentNames =>
      Map.unmodifiable(_uploadedDocumentNames);

  Map<String, VehicleDocumentFile> get selectedDocuments =>
      Map.unmodifiable(_selectedDocuments);

  VehicleDocumentFile? getSelectedDocument(String docKey) =>
      _selectedDocuments[docKey];

  String? get seatingCapacityError =>
      seatingCapacityInt == null ? 'Enter a positive integer' : null;

  String? get mfgYearError {
    final trimmed = _mfgYear.trim();
    if (trimmed.isEmpty) return null;
    return mfgYearInt == null
        ? 'Enter year ($minMfgYear-${DateTime.now().year})'
        : null;
  }

  static int? parseSeatingCapacityInt(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(
      r'^(\d+)(?:\s+seats?)?$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match == null) return null;
    final parsed = int.tryParse(match.group(1)!);
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  static int? parseMfgYearInt(String raw, {int? maxYear}) {
    final trimmed = raw.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(trimmed)) return null;
    final parsed = int.tryParse(trimmed);
    final upperBound = maxYear ?? DateTime.now().year;
    if (parsed == null || parsed < minMfgYear || parsed > upperBound) {
      return null;
    }
    return parsed;
  }

  static bool isBundledAssetPath(String path) =>
      path.trim().toLowerCase().startsWith('assets/');

  /// Evaluates Step 1 validation without mutating UI error state.
  ///
  /// Required: Bus Name, Registration Number, Vehicle Category, Seating
  /// Capacity, AC Type, Price per km, and Base City.
  /// Optional: Seating Layout, Fuel Type, State, Model Year (must be valid
  /// `minMfgYear..currentYear` when non-empty), Description, and Listing Status.
  Map<String, String> computeStep1FieldErrors({
    required String vehicleName,
    required String regNumber,
    int? maxYear,
  }) {
    final Map<String, String> errors = <String, String>{};
    if (vehicleName.trim().isEmpty) {
      errors['vehicle_name'] = 'Enter bus name';
    }
    if (regNumber.trim().isEmpty) {
      errors['reg_number'] = 'Enter registration number';
    } else if (!FormValidationHelper.isValidIndianVehicleRegNumber(regNumber)) {
      errors['reg_number'] = 'Enter valid reg. number (e.g. TN 38 AB 4567)';
    }
    final trimmedCategory = _vehicleCategory.trim();
    if (!vehicleCategoryOptions.contains(trimmedCategory)) {
      errors['vehicle_category'] = 'Select a vehicle category';
    }
    if (seatingCapacityInt == null) {
      errors['seating_capacity'] = 'Enter a positive seating capacity';
    }
    if (!acTypeOptions.contains(_acType.trim())) {
      errors['ac_type'] = 'Select AC type';
    }
    if (pricePerKmValue == null) {
      errors['price_per_km'] = 'Enter a positive price per km';
    }
    if (_baseCity.trim().isEmpty) {
      errors['base_city'] = 'Enter base city';
    }
    final trimmedYear = _mfgYear.trim();
    final upperBound = maxYear ?? DateTime.now().year;
    if (trimmedYear.isNotEmpty &&
        parseMfgYearInt(trimmedYear, maxYear: upperBound) == null) {
      errors['mfg_year'] = 'Enter year ($minMfgYear-$upperBound)';
    }
    if (_seatingLayout.trim().isNotEmpty &&
        !seatingLayoutOptions.contains(_seatingLayout.trim())) {
      errors['seating_layout'] = 'Select a valid seating layout';
    }
    if (_fuelType.trim().isNotEmpty &&
        !fuelTypeOptions.contains(_fuelType.trim())) {
      errors['fuel_type'] = 'Select a valid fuel type';
    }
    return errors;
  }

  String? validateStep1Fields({
    required String vehicleName,
    required String regNumber,
    int? maxYear,
  }) {
    final errors = computeStep1FieldErrors(
      vehicleName: vehicleName,
      regNumber: regNumber,
      maxYear: maxYear,
    );
    if (errors.isEmpty) return null;
    if (errors.containsKey('vehicle_name')) {
      return 'Please enter bus name.';
    }
    if (errors.containsKey('reg_number')) {
      return regNumber.trim().isEmpty
          ? 'Please enter registration number.'
          : 'Please enter a valid registration number (e.g. TN 38 AB 4567).';
    }
    if (errors.containsKey('vehicle_category')) {
      return 'Please select a vehicle category.';
    }
    if (errors.containsKey('seating_capacity')) {
      return 'Seating capacity must be a positive integer.';
    }
    if (errors.containsKey('ac_type')) {
      return 'Please select AC type.';
    }
    if (errors.containsKey('price_per_km')) {
      return 'Price per km must be a positive number.';
    }
    if (errors.containsKey('base_city')) {
      return 'Please enter base city.';
    }
    final upperBound = maxYear ?? DateTime.now().year;
    if (errors.containsKey('mfg_year')) {
      return 'Model year must be between $minMfgYear and $upperBound.';
    }
    return 'Please check the highlighted fields (*).';
  }

  /// Validates Step 1 on Next button click and updates red borders/errors only then.
  bool validateStep1OnSubmit({
    required String vehicleName,
    required String regNumber,
    int? maxYear,
  }) {
    final errors = computeStep1FieldErrors(
      vehicleName: vehicleName,
      regNumber: regNumber,
      maxYear: maxYear,
    );
    _step1FieldErrors = errors;
    _step1InvalidFields = errors.keys.toSet();
    _step1ValidationError = errors.isEmpty
        ? null
        : validateStep1Fields(
            vehicleName: vehicleName,
            regNumber: regNumber,
            maxYear: maxYear,
          );
    notifyListeners();
    return errors.isEmpty;
  }

  static String slotForPhoto(Map<String, String> photo) {
    final explicitSlot = (photo['slot'] ?? '').trim().toLowerCase();
    if (explicitSlot == coverPhotoSlot) return coverPhotoSlot;
    if (explicitSlot == galleryPhotoSlot) return galleryPhotoSlot;
    final label = (photo['label'] ?? '').trim().toLowerCase();
    if (label == 'cover' || label == 'cover photo' || label == 'exterior') {
      return coverPhotoSlot;
    }
    return galleryPhotoSlot;
  }

  static String _slotForPhoto(Map<String, String> photo) =>
      slotForPhoto(photo);

  /// Uploaded Main Cover Photo (excludes bundled asset placeholders).
  Map<String, String>? get coverPhoto {
    for (final photo in _photos) {
      final path = (photo['path'] ?? '').trim();
      if (_slotForPhoto(photo) == coverPhotoSlot &&
          path.isNotEmpty &&
          !isBundledAssetPath(path)) {
        return photo;
      }
    }
    return null;
  }

  /// Uploaded Gallery / 360° Exterior Photos in selection order
  /// (excludes bundled asset placeholders).
  List<Map<String, String>> get galleryPhotos => _photos
      .where((photo) {
        final path = (photo['path'] ?? '').trim();
        return _slotForPhoto(photo) == galleryPhotoSlot &&
            path.isNotEmpty &&
            !isBundledAssetPath(path);
      })
      .toList(growable: false);

  bool get hasCoverPhoto => coverPhoto != null;

  /// Step 2 Amenities and Photos are optional on navigation.
  Map<String, String> computeStep2FieldErrors() => const <String, String>{};

  Set<String> computeStep2InvalidFields() =>
      computeStep2FieldErrors().keys.toSet();

  bool validateStep2OnSubmit() {
    final errors = computeStep2FieldErrors();
    _step2FieldErrors = errors;
    _step2InvalidFields = errors.keys.toSet();
    _step2ValidationError = null;
    notifyListeners();
    return errors.isEmpty;
  }

  /// Step 3 Documents (Vehicle RC, Tourist Permit, Fitness Certificate (FC))
  /// are all optional.
  Set<String> computeStep3InvalidFields() => const <String>{};

  bool validateStep3OnSubmit() {
    if (!_confirmedAccuracy) {
      _step3InvalidFields = computeStep3InvalidFields();
      _step3ValidationError =
          'Please confirm that your bus information and documents are accurate.';
      notifyListeners();
      return false;
    }

    _step3InvalidFields = const <String>{};
    _step3ValidationError = null;
    notifyListeners();
    return true;
  }

  /// Validates Step 3 confirmation, then verifies Step 1 mandatory fields and
  /// Step 2 before allowing local publish handoff.
  int? validateAllStepsForReviewSubmit({
    required String vehicleName,
    required String regNumber,
    int? maxYear,
  }) {
    if (!validateStep3OnSubmit()) {
      return 3;
    }
    if (!validateStep1OnSubmit(
      vehicleName: vehicleName,
      regNumber: regNumber,
      maxYear: maxYear,
    )) {
      return 1;
    }
    if (!validateStep2OnSubmit()) {
      return 2;
    }
    return null;
  }

  bool beginListingSubmission() {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    return true;
  }

  void finishListingSubmission() {
    if (!_isSubmitting) return;
    _isSubmitting = false;
    notifyListeners();
  }

  /// Validates and stores an actual document picked via camera, gallery, or file browser.
  String? applyPickedDocument(String docKey, PickedDocumentData picked) {
    if (!supportedDocumentKeys.contains(docKey)) {
      return 'Unsupported document slot.';
    }
    if (picked.readError != null && picked.readError!.trim().isNotEmpty) {
      return picked.readError;
    }

    final bool hasReadableBytes =
        picked.bytes != null && picked.bytes!.isNotEmpty;
    final bool hasReadablePath = picked.filePath != null &&
        picked.filePath!.trim().isNotEmpty &&
        !isBundledAssetPath(picked.filePath!) &&
        File(picked.filePath!).existsSync();

    if (!hasReadableBytes && !hasReadablePath) {
      return 'Selected file is empty or unreadable. Please choose a valid JPG, JPEG, PNG, WEBP, or PDF file.';
    }

    return validateAndUploadDocument(
      docKey: docKey,
      fileNameOrPath: picked.fileName,
      filePath: picked.filePath,
      bytes: picked.bytes,
      fileSizeBytes: picked.bytes?.length ?? picked.fileSizeBytes,
    );
  }

  /// Validates document format (JPG/JPEG/PNG/WEBP/PDF) and maximum 4 MB size
  /// before recording the selected document.
  String? validateAndUploadDocument({
    required String docKey,
    required String fileNameOrPath,
    String? filePath,
    Uint8List? bytes,
    int? fileSizeBytes,
  }) {
    if (!supportedDocumentKeys.contains(docKey)) {
      return 'Unsupported document slot.';
    }
    final int? resolvedSize = bytes?.length ?? fileSizeBytes;
    final fileError = FormValidationHelper.validateDocumentFile(
      fileNameOrPath: fileNameOrPath,
      fileSizeBytes: resolvedSize,
    );
    if (fileError != null) {
      return fileError;
    }

    final trimmedName = fileNameOrPath.trim();
    final dotIndex = trimmedName.lastIndexOf('.');
    final ext = dotIndex >= 0 && dotIndex < trimmedName.length - 1
        ? trimmedName.substring(dotIndex + 1).toLowerCase()
        : '';

    _selectedDocuments[docKey] = VehicleDocumentFile(
      docKey: docKey,
      fileName: trimmedName,
      extension: ext,
      filePath: filePath,
      bytes: bytes,
      fileSizeBytes: resolvedSize ?? 0,
    );
    _uploadedDocuments.add(docKey);
    _uploadedDocumentNames[docKey] = trimmedName;
    _locallyReplacedDocuments.add(docKey);
    notifyListeners();
    return null;
  }

  BackendValidationResult applyBackendValidationErrors(
    Map<String, dynamic> responseJson, {
    required String vehicleName,
    required String regNumber,
  }) {
    final result = FormValidationHelper.mapBackendValidationErrors(
      responseJson: responseJson,
      backendToUiFieldMap: backendFieldToUiKeyMap,
      fallbackLocalInvalidFields: () => {
        ...computeStep1FieldErrors(
          vehicleName: vehicleName,
          regNumber: regNumber,
        ).keys,
        ...computeStep2InvalidFields(),
        ...computeStep3InvalidFields(),
      },
    );

    const step1Keys = {
      'vehicle_name',
      'reg_number',
      'vehicle_category',
      'seating_capacity',
      'ac_type',
      'seating_layout',
      'fuel_type',
      'listing_status',
      'price_per_km',
      'base_city',
      'state',
      'mfg_year',
      'description',
    };
    const step2Keys = {'amenities', 'photos'};
    const step3Keys = {'doc_rc', 'doc_permit', 'doc_fitness'};

    _step1InvalidFields = result.invalidFields.intersection(step1Keys);
    _step1FieldErrors = {
      for (final key in _step1InvalidFields) key: result.message,
    };
    _step1ValidationError =
        _step1InvalidFields.isNotEmpty ? result.message : null;

    _step2InvalidFields = result.invalidFields.intersection(step2Keys);
    _step2FieldErrors = {
      for (final key in _step2InvalidFields) key: result.message,
    };
    _step2ValidationError =
        _step2InvalidFields.isNotEmpty ? result.message : null;

    _step3InvalidFields = result.invalidFields.intersection(step3Keys);
    _step3ValidationError = result.message;

    notifyListeners();
    return result;
  }

  void clearAllValidationState() {
    _step1InvalidFields = <String>{};
    _step1FieldErrors = <String, String>{};
    _step1ValidationError = null;
    _step2InvalidFields = <String>{};
    _step2FieldErrors = <String, String>{};
    _step2ValidationError = null;
    _step3InvalidFields = <String>{};
    _step3ValidationError = null;
    notifyListeners();
  }

  /// Prepares local validated details map for UI/future insert integration without
  /// fabricating numeric dropdown IDs or including `Listing Status`.
  Map<String, dynamic>? buildSaveDetailsPayload({
    required String vehicleName,
    required String regNumber,
    Map<String, dynamic>? vehicleCategoryIds,
    int? maxYear,
  }) {
    final validationError = validateStep1Fields(
      vehicleName: vehicleName,
      regNumber: regNumber,
      maxYear: maxYear,
    );
    if (validationError != null) return null;

    final seats = seatingCapacityInt;
    final price = pricePerKmValue;
    if (seats == null || price == null) return null;

    final year = _mfgYear.trim().isEmpty
        ? null
        : parseMfgYearInt(_mfgYear.trim(), maxYear: maxYear);
    final trimmedCategory = _vehicleCategory.trim();
    final dynamic resolvedCategoryId =
        vehicleCategoryIds != null ? vehicleCategoryIds[trimmedCategory] : null;

    return {
      'bus_name': vehicleName.trim(),
      'bus_number':
          FormValidationHelper.formatIndianVehicleRegNumber(regNumber),
      'category': trimmedCategory,
      if (resolvedCategoryId != null) 'category_id': resolvedCategoryId,
      'seats': seats,
      'ac_type': _acType.trim(),
      if (_seatingLayout.trim().isNotEmpty)
        'seating_layout': _seatingLayout.trim(),
      if (_fuelType.trim().isNotEmpty) 'fuel_type': _fuelType.trim(),
      'price_per_km': price,
      'city': _baseCity.trim(),
      if (_state.trim().isNotEmpty) 'state': _state.trim(),
      'year': ?year,
      'description': ?normalizedVehicleDescription,
    };
  }

  /// Prepares local review summary map ONLY when confirmation checkbox is
  /// checked (`is_confirmed: 1`) and all required fields pass validation.
  /// Excludes `listing_status` from insert payload data pending API confirmation.
  Map<String, dynamic>? buildSubmitReviewPayload({
    required String vehicleName,
    required String regNumber,
    Map<String, dynamic>? vehicleCategoryIds,
    int? maxYear,
  }) {
    if (!_confirmedAccuracy) return null;

    final details = buildSaveDetailsPayload(
      vehicleName: vehicleName,
      regNumber: regNumber,
      vehicleCategoryIds: vehicleCategoryIds,
      maxYear: maxYear,
    );
    if (details == null) return null;
    if (computeStep2InvalidFields().isNotEmpty) return null;
    if (computeStep3InvalidFields().isNotEmpty) return null;

    return {
      ...details,
      if (coverPhoto != null) 'cover_photo': coverPhoto!['path'],
      'gallery': galleryPhotos.map((p) => p['path']!).toList(growable: false),
      'amenities': orderedSelectedAmenities,
      'documents': _uploadedDocuments.toList(growable: false),
      'is_confirmed': 1,
    };
  }

  /// Resets all listing steps back to an empty new-listing state.
  /// Preserves loaded API `2508` dropdown cache and `lastCreatedBusId`.
  void resetListingForm() {
    _currentStep = 1;
    _vehicleCategory = '';
    _hasEditedVehicleCategory = false;
    _seatingCapacity = '';
    _acType = '';
    _seatingLayout = '';
    _fuelType = '';
    _pricePerKm = '';
    _baseCity = '';
    _state = defaultState;
    _mfgYear = '';
    _vehicleDescription = '';
    _listingStatus = OwnerListingDropdownConfig.defaultListingStatus;
    _photos.clear();
    _selectedAmenities.clear();
    _confirmedAccuracy = false;
    _uploadedDocuments.clear();
    _uploadedDocumentNames.clear();
    _selectedDocuments.clear();
    _locallyReplacedDocuments.clear();
    _pendingStatusSyncBusId = null;
    _editingBusId = null;
    _editVehicleName = null;
    _editRegNumber = null;
    _editBaseline = <String, String>{};
    _submissionError = null;
    clearAllValidationState();
  }

  static bool isRemoteMediaPath(String? pathOrUrl) {
    final lower = pathOrUrl?.trim().toLowerCase() ?? '';
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

  List<String> get localNewGalleryPhotoPaths => galleryPhotos
      .map((p) => (p['path'] ?? '').trim())
      .where((path) => path.isNotEmpty && !isRemoteMediaPath(path))
      .toList(growable: false);

  String? get localNewCoverPhotoPath {
    final path = (coverPhoto?['path'] ?? '').trim();
    if (path.isEmpty || isRemoteMediaPath(path)) return null;
    return path;
  }

  /// Loads API `2508` dropdown master options (`899`–`904`).
  /// Caches loaded options and retains existing valid cached options on failure.
  Future<bool> loadDropdownMasterList({
    String? cid,
    bool forceRefresh = false,
  }) async {
    if (_dropdownLoadInFlight != null && !forceRefresh) {
      return _dropdownLoadInFlight!;
    }
    if (OwnerListingDropdownConfig.hasRemoteOptions && !forceRefresh) {
      return true;
    }

    final future = _performLoadDropdownMasterList(cid: cid);
    _dropdownLoadInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_dropdownLoadInFlight, future)) {
        _dropdownLoadInFlight = null;
      }
    }
  }

  Future<bool> _performLoadDropdownMasterList({String? cid}) async {
    _isDropdownLoading = true;
    _dropdownError = null;
    notifyListeners();

    try {
      final BusDropdownListResponseModel response =
          await BusApiService.fetchDropdownMasterList(cid: cid);

      if (response.error || !response.hasAnyOptions) {
        _dropdownError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load vehicle dropdown options. Please retry.';
        return false;
      }

      OwnerListingDropdownConfig.configure(
        vehicleCategories: response.vehicleCategories
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        acTypes: response.acTypes
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        seatingLayouts: response.seatingLayouts
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        fuelTypes: response.fuelTypes
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        amenities: response.amenities
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        listingStatuses: response.busStatuses
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        tripTypes: response.tripTypes
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        tripPurposes: response.tripPurposes
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        bookingFors: response.bookingFors
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        altRelations: response.altRelations
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        bookingStatuses: response.bookingStatuses
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        paymentMethods: response.paymentMethods
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        sortOptions: response.sortOptions
            .map((e) => e.toConfigOption())
            .toList(growable: false),
        markAsRemoteLoaded: true,
      );

      // Normalize status if user previously held legacy 'Maintenance' label.
      if (_listingStatus.trim().toLowerCase() == 'maintenance' &&
          listingStatusOptions.contains('Under Maintenance')) {
        _listingStatus = 'Under Maintenance';
      }

      // Re-align already selected amenities to canonical case if needed.
      if (_selectedAmenities.isNotEmpty) {
        final refreshed = _selectedAmenities
            .map(_resolveCanonicalAmenity)
            .whereType<String>()
            .toSet();
        _selectedAmenities
          ..clear()
          ..addAll(refreshed);
      }

      _dropdownError = null;
      return true;
    } on BusApiException catch (e) {
      _dropdownError = e.message;
      return false;
    } catch (_) {
      _dropdownError = 'Unable to load dropdown options right now.';
      return false;
    } finally {
      _isDropdownLoading = false;
      notifyListeners();
    }
  }

  static String _formatPricePerKm(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  String? _resolveInsertIdsError() {
    if (selectedCategoryId == null) {
      return 'Unable to resolve Vehicle Category ID from server. Tap Retry on dropdowns and try again.';
    }
    if (selectedAcTypeId == null) {
      return 'Unable to resolve AC Type ID from server. Tap Retry on dropdowns and try again.';
    }
    if (_seatingLayout.trim().isNotEmpty && selectedSeatingLayoutId == null) {
      return 'Unable to resolve Seating Layout ID from server. Tap Retry on dropdowns and try again.';
    }
    if (_fuelType.trim().isNotEmpty && selectedFuelTypeId == null) {
      return 'Unable to resolve Fuel Type ID from server. Tap Retry on dropdowns and try again.';
    }
    for (final amenity in orderedSelectedAmenities) {
      final id = OwnerListingDropdownConfig.resolveIdForLabel(
        OwnerListingDropdownConfig.amenityEntries,
        amenity,
      );
      if (id == null) {
        return 'Unable to resolve ID for amenity "$amenity". Tap Retry on dropdowns and try again.';
      }
    }
    return null;
  }

  /// Validates all steps, resolves API `2508` IDs (fetching once if needed),
  /// and submits the Bus Insert (`type: 2512`) multipart request.
  ///
  /// Does not reset form data on validation or server failure.
  Future<BusSubmissionOutcome> submitBusListing({
    required String vehicleName,
    required String regNumber,
    String? cid,
    String? token,
    int? maxYear,
  }) async {
    if (!beginListingSubmission()) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Listing submission already in progress.',
      );
    }

    _submissionError = null;
    _lastSubmissionSuccessMessage = null;

    try {
      final int? failingStep = validateAllStepsForReviewSubmit(
        vehicleName: vehicleName,
        regNumber: regNumber,
        maxYear: maxYear,
      );
      if (failingStep != null) {
        final String validationMsg;
        if (failingStep == 3) {
          validationMsg = _step3ValidationError ??
              'Please confirm the accuracy checkbox.';
        } else if (failingStep == 1) {
          validationMsg = _step1ValidationError ??
              'Please complete all required bus details (*).';
        } else {
          validationMsg = _step2ValidationError ??
              'Please review Step 2 details.';
        }
        _submissionError = validationMsg;
        return BusSubmissionOutcome(
          success: false,
          failingStep: failingStep,
          message: validationMsg,
        );
      }

      if (!hasLoadedRemoteDropdowns || _resolveInsertIdsError() != null) {
        await loadDropdownMasterList(cid: cid, forceRefresh: true);
      }

      final idError = _resolveInsertIdsError();
      if (idError != null) {
        _submissionError = idError;
        notifyListeners();
        return BusSubmissionOutcome(
          success: false,
          failingStep: 1,
          message: idError,
        );
      }

      final seats = seatingCapacityInt!;
      final price = pricePerKmValue!;
      final trimmedName = vehicleName.trim();
      final formattedReg =
          FormValidationHelper.formatIndianVehicleRegNumber(regNumber);
      final year = _mfgYear.trim().isEmpty
          ? null
          : parseMfgYearInt(_mfgYear.trim(), maxYear: maxYear);

      // Step 1: Capture selected initial listing status before API 2512 insert.
      final String? initialStatusId = selectedListingStatusId;
      final String selectedStatusLabel = _listingStatus.trim().isNotEmpty
          ? _listingStatus.trim()
          : OwnerListingDropdownConfig.defaultListingStatus;

      // Step 2: Create the vehicle via API 2512 (or reuse already-created ID on
      // retry after a partial status-sync failure so API 2512 never duplicates).
      late final String createdBusId;
      String? insertSuccessMessage;
      final String? alreadyCreatedBusId = _pendingStatusSyncBusId;
      if (alreadyCreatedBusId != null && alreadyCreatedBusId.isNotEmpty) {
        createdBusId = alreadyCreatedBusId;
      } else {
        final BusMutationResponseModel response = await BusApiService.insertBus(
          cid: cid,
          token: token,
          busName: trimmedName,
          busNumber: formattedReg,
          categoryId: selectedCategoryId!,
          seats: seats,
          acTypeId: selectedAcTypeId!,
          seatingLayoutId: selectedSeatingLayoutId,
          fuelTypeId: selectedFuelTypeId,
          pricePerKm: _formatPricePerKm(price),
          city: _baseCity.trim(),
          state: _state.trim(),
          year: year,
          amenitiesCsvIds: selectedAmenitiesCsvIds,
          description: normalizedVehicleDescription,
          coverPhotoPath: localNewCoverPhotoPath,
          galleryPhotoPaths: localNewGalleryPhotoPaths,
          rcDoc: _selectedDocuments['rc'],
          permitDoc: _selectedDocuments['permit'],
          fcDoc: _selectedDocuments['fitness'],
        );

        if (response.error) {
          final bool isUnauthorized =
              AuthProvider.isUnauthorizedErrorMessage(response.errorMsg);
          if (isUnauthorized) {
            final authMsg = response.errorMsg.isNotEmpty
                ? response.errorMsg
                : 'Your session has expired. Please log in again.';
            _submissionError = authMsg;
            notifyListeners();
            return BusSubmissionOutcome(
              success: false,
              unauthorized: true,
              message: authMsg,
            );
          }

          final mapped = applyBackendValidationErrors(
            response.rawJson,
            vehicleName: trimmedName,
            regNumber: formattedReg,
          );
          final errMsg = response.errorMsg.isNotEmpty
              ? response.errorMsg
              : mapped.message;
          _submissionError = errMsg;
          int? mappedStep;
          if (_step1InvalidFields.isNotEmpty) {
            mappedStep = 1;
          } else if (_step2InvalidFields.isNotEmpty) {
            mappedStep = 2;
          }
          notifyListeners();
          return BusSubmissionOutcome(
            success: false,
            failingStep: mappedStep,
            message: errMsg,
          );
        }

        if (response.busId == null || response.busId!.isEmpty) {
          const msg =
              'Server did not return the created bus ID. Please verify in My Fleet or retry.';
          _submissionError = msg;
          notifyListeners();
          return const BusSubmissionOutcome(
            success: false,
            message: msg,
          );
        }

        createdBusId = response.busId!;
        _lastCreatedBusId = createdBusId;
        insertSuccessMessage = response.errorMsg;
      }

      // Step 3: Apply selected Paused ('2') or Under Maintenance ('3') status via
      // API 2513, since API 2512 omits status and defaults new vehicles to Active ('1').
      final bool needsStatusUpdate =
          initialStatusId != null && initialStatusId != '1';
      if (needsStatusUpdate) {
        _pendingStatusSyncBusId = createdBusId;
        String? partialFailureMsg;
        bool partialUnauthorized = false;
        try {
          final statusResponse = await BusApiService.updateBus(
            cid: cid,
            token: token,
            busId: createdBusId,
            statusCode: initialStatusId,
          );
          if (statusResponse.error) {
            partialUnauthorized =
                AuthProvider.isUnauthorizedErrorMessage(statusResponse.errorMsg);
            final reason = statusResponse.errorMsg.trim();
            partialFailureMsg = reason.isNotEmpty
                ? 'Vehicle created (#$createdBusId), but its $selectedStatusLabel status could not be applied: $reason'
                : 'Vehicle created (#$createdBusId), but its $selectedStatusLabel status could not be applied. You can update it from My Registered Fleet.';
          } else {
            _pendingStatusSyncBusId = null;
          }
        } on UnauthorizedApiException catch (e) {
          partialUnauthorized = true;
          partialFailureMsg =
              'Vehicle created (#$createdBusId), but its $selectedStatusLabel status could not be applied: ${e.message}';
        } on BusApiException catch (e) {
          partialFailureMsg =
              'Vehicle created (#$createdBusId), but its $selectedStatusLabel status could not be applied: ${e.message}';
        } catch (_) {
          partialFailureMsg =
              'Vehicle created (#$createdBusId), but its $selectedStatusLabel status could not be applied. You can update it from My Registered Fleet.';
        }

        if (partialFailureMsg != null) {
          _submissionError = partialFailureMsg;
          _hasLoadedMyBuses = false;
          notifyListeners();
          // Refresh API 2516 so the dashboard reflects the actual saved backend status.
          try {
            await fetchMyBuses(cid: cid, token: token, forceRefresh: true);
          } catch (_) {}
          return BusSubmissionOutcome(
            success: false,
            unauthorized: partialUnauthorized,
            message: partialFailureMsg,
            busId: createdBusId,
          );
        }
      } else {
        _pendingStatusSyncBusId = null;
      }

      _lastSubmissionSuccessMessage =
          (insertSuccessMessage != null && insertSuccessMessage.isNotEmpty)
              ? insertSuccessMessage
              : 'Bus listing published successfully!';
      _submissionError = null;
      _hasLoadedMyBuses = false;
      notifyListeners();

      // Step 4: Refresh Owner My Buses cache (API 2516).
      try {
        await fetchMyBuses(cid: cid, token: token, forceRefresh: true);
      } catch (_) {}

      return BusSubmissionOutcome(
        success: true,
        message: _lastSubmissionSuccessMessage!,
        busId: createdBusId,
      );
    } on UnauthorizedApiException catch (e) {
      _submissionError = e.message;
      notifyListeners();
      return BusSubmissionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BusApiException catch (e) {
      _submissionError = e.message;
      notifyListeners();
      return BusSubmissionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg = 'Something went wrong while publishing. Please try again.';
      _submissionError = msg;
      notifyListeners();
      return const BusSubmissionOutcome(
        success: false,
        message: msg,
      );
    } finally {
      finishListingSubmission();
    }
  }

  /// Prepares provider state for updating an existing verified backend bus (`2513`)
  /// using known server fields/URLs (does not call an unverified fetch API).
  void loadExistingBusForEdit({
    required String busId,
    required String busName,
    required String busNumber,
    required String category,
    required String seats,
    required String acType,
    String seatingLayout = '',
    String fuelType = '',
    required String pricePerKm,
    required String city,
    String state = defaultState,
    String year = '',
    String description = '',
    String listingStatus = OwnerListingDropdownConfig.defaultListingStatus,
    Iterable<String> amenities = const <String>[],
    String? remoteCoverUrl,
    List<String> remoteGalleryUrls = const <String>[],
    String? remoteRcUrl,
    String? remotePermitUrl,
    String? remoteFcUrl,
  }) {
    final trimmedId = busId.trim();
    if (trimmedId.isEmpty ||
        trimmedId == '0' ||
        trimmedId.startsWith('veh_owner_')) {
      throw ArgumentError('Valid backend busId is required for API 2513 edit.');
    }

    resetListingForm();
    _editingBusId = trimmedId;
    _editVehicleName = busName.trim();
    _editRegNumber = FormValidationHelper.formatIndianVehicleRegNumber(busNumber);
    _vehicleCategory = category.trim();
    _hasEditedVehicleCategory = _vehicleCategory.isNotEmpty;
    _seatingCapacity = seats.trim();
    _acType = acType.trim();
    _seatingLayout = seatingLayout.trim();
    _fuelType = fuelType.trim();
    _pricePerKm = pricePerKm.trim();
    _baseCity = city.trim();
    _state = state.trim();
    _mfgYear = year.trim();
    _vehicleDescription = description.trim();
    _listingStatus = listingStatus.trim().isNotEmpty
        ? listingStatus.trim()
        : OwnerListingDropdownConfig.defaultListingStatus;
    setSelectedAmenities(amenities);

    final trimmedCover = remoteCoverUrl?.trim() ?? '';
    if (trimmedCover.isNotEmpty) {
      _photos.add({
        'slot': coverPhotoSlot,
        'label': 'Cover Photo',
        'path': trimmedCover,
        if (isRemoteMediaPath(trimmedCover)) 'is_remote': 'true',
      });
    }
    int remoteIdx = 1;
    for (final rawUrl in remoteGalleryUrls) {
      final trimmedUrl = rawUrl.trim();
      if (trimmedUrl.isEmpty) continue;
      _photos.add({
        'slot': galleryPhotoSlot,
        'label': 'Gallery $remoteIdx',
        'path': trimmedUrl,
        if (isRemoteMediaPath(trimmedUrl)) 'is_remote': 'true',
      });
      remoteIdx++;
    }
    _sortPhotosBySlotOrder();

    void seedRemoteDoc(String docKey, String? url) {
      final trimmedUrl = url?.trim() ?? '';
      if (trimmedUrl.isEmpty) return;
      final fileName = trimmedUrl.split('/').last.trim();
      final dotIdx = fileName.lastIndexOf('.');
      final ext = dotIdx >= 0 && dotIdx < fileName.length - 1
          ? fileName.substring(dotIdx + 1).toLowerCase()
          : 'pdf';
      _selectedDocuments[docKey] = VehicleDocumentFile(
        docKey: docKey,
        fileName: fileName.isNotEmpty ? fileName : '$docKey.$ext',
        extension: ext,
        filePath: trimmedUrl,
        fileSizeBytes: 0,
      );
      _uploadedDocuments.add(docKey);
      _uploadedDocumentNames[docKey] =
          fileName.isNotEmpty ? fileName : trimmedUrl;
    }

    seedRemoteDoc('rc', remoteRcUrl);
    seedRemoteDoc('permit', remotePermitUrl);
    seedRemoteDoc('fitness', remoteFcUrl);
    _locallyReplacedDocuments.clear();

    _editBaseline = {
      'bus_name': busName.trim(),
      'bus_number':
          FormValidationHelper.formatIndianVehicleRegNumber(busNumber),
      'category': _vehicleCategory,
      'seats': seatingCapacityInt?.toString() ?? _seatingCapacity,
      'ac_type': _acType,
      'seating_layout': _seatingLayout,
      'fuel_type': _fuelType,
      'price_per_km': pricePerKmValue != null
          ? _formatPricePerKm(pricePerKmValue!)
          : _pricePerKm,
      'city': _baseCity,
      'state': _state,
      'year': _mfgYear,
      'amenities': orderedSelectedAmenities.join(','),
      'description': _vehicleDescription,
      'status': _listingStatus,
    };
    notifyListeners();
  }

  /// Submits Bus Update (`type: 2513`) using an explicit verified [busId]
  /// (or [editingBusId]), sending only changed fields, appending only new local
  /// gallery files, and uploading only replaced local documents.
  Future<BusSubmissionOutcome> updateBusListing({
    String? busId,
    required String vehicleName,
    required String regNumber,
    String? cid,
    String? token,
    int? maxYear,
  }) async {
    final resolvedBusId = (busId ?? _editingBusId ?? '').trim();
    if (resolvedBusId.isEmpty ||
        resolvedBusId == '0' ||
        resolvedBusId.startsWith('veh_owner_')) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Missing valid backend bus ID for update.',
      );
    }

    if (!beginListingSubmission()) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Listing submission already in progress.',
      );
    }

    _submissionError = null;
    _lastSubmissionSuccessMessage = null;

    try {
      final int? failingStep = validateStep1OnSubmit(
            vehicleName: vehicleName,
            regNumber: regNumber,
            maxYear: maxYear,
          )
          ? (validateStep2OnSubmit() ? null : 2)
          : 1;
      if (failingStep != null) {
        final msg = failingStep == 1
            ? (_step1ValidationError ??
                'Please complete all required bus details (*).')
            : (_step2ValidationError ?? 'Please check Step 2 details.');
        _submissionError = msg;
        return BusSubmissionOutcome(
          success: false,
          failingStep: failingStep,
          message: msg,
        );
      }

      if (!hasLoadedRemoteDropdowns || _resolveInsertIdsError() != null) {
        await loadDropdownMasterList(cid: cid, forceRefresh: true);
      }

      final idError = _resolveInsertIdsError();
      if (idError != null) {
        _submissionError = idError;
        notifyListeners();
        return BusSubmissionOutcome(
          success: false,
          failingStep: 1,
          message: idError,
        );
      }

      final trimmedName = vehicleName.trim();
      final formattedReg =
          FormValidationHelper.formatIndianVehicleRegNumber(regNumber);
      final currentSeats = seatingCapacityInt!;
      final currentPrice = _formatPricePerKm(pricePerKmValue!);
      final currentYear = _mfgYear.trim().isEmpty
          ? null
          : parseMfgYearInt(_mfgYear.trim(), maxYear: maxYear);
      final currentAmenitiesKey = orderedSelectedAmenities.join(',');

      final bool hasBaseline = _editBaseline.isNotEmpty;
      bool changed(String key, String current) =>
          !hasBaseline || _editBaseline[key] != current;

      final BusMutationResponseModel response = await BusApiService.updateBus(
        cid: cid,
        token: token,
        busId: resolvedBusId,
        busName: changed('bus_name', trimmedName) ? trimmedName : null,
        busNumber: changed('bus_number', formattedReg) ? formattedReg : null,
        categoryId:
            changed('category', _vehicleCategory.trim()) ? selectedCategoryId : null,
        seats: changed('seats', currentSeats.toString()) ? currentSeats : null,
        acTypeId: changed('ac_type', _acType.trim()) ? selectedAcTypeId : null,
        seatingLayoutId: changed('seating_layout', _seatingLayout.trim())
            ? (selectedSeatingLayoutId ?? '')
            : null,
        fuelTypeId: changed('fuel_type', _fuelType.trim())
            ? (selectedFuelTypeId ?? '')
            : null,
        pricePerKm: changed('price_per_km', currentPrice) ? currentPrice : null,
        city: changed('city', _baseCity.trim()) ? _baseCity.trim() : null,
        state: changed('state', _state.trim()) ? _state.trim() : null,
        year: changed('year', currentYear?.toString() ?? '') ? currentYear : null,
        amenitiesCsvIds: changed('amenities', currentAmenitiesKey)
            ? selectedAmenitiesCsvIds
            : null,
        description: changed('description', normalizedVehicleDescription ?? '')
            ? (normalizedVehicleDescription ?? '')
            : null,
        statusCode: changed('status', _listingStatus.trim())
            ? selectedListingStatusId
            : null,
        coverPhotoPath: localNewCoverPhotoPath,
        newGalleryPhotoPaths: localNewGalleryPhotoPaths,
        rcDoc: _locallyReplacedDocuments.contains('rc')
            ? _selectedDocuments['rc']
            : null,
        permitDoc: _locallyReplacedDocuments.contains('permit')
            ? _selectedDocuments['permit']
            : null,
        fcDoc: _locallyReplacedDocuments.contains('fitness')
            ? _selectedDocuments['fitness']
            : null,
      );

      if (response.error) {
        final bool isUnauthorized =
            AuthProvider.isUnauthorizedErrorMessage(response.errorMsg);
        if (isUnauthorized) {
          final authMsg = response.errorMsg.isNotEmpty
              ? response.errorMsg
              : 'Your session has expired. Please log in again.';
          _submissionError = authMsg;
          notifyListeners();
          return BusSubmissionOutcome(
            success: false,
            unauthorized: true,
            message: authMsg,
          );
        }
        final mapped = applyBackendValidationErrors(
          response.rawJson,
          vehicleName: trimmedName,
          regNumber: formattedReg,
        );
        final errMsg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : mapped.message;
        _submissionError = errMsg;
        notifyListeners();
        return BusSubmissionOutcome(
          success: false,
          message: errMsg,
        );
      }

      _lastSubmissionSuccessMessage = response.errorMsg.isNotEmpty
          ? response.errorMsg
          : 'Bus listing updated successfully!';
      _submissionError = null;
      _hasLoadedMyBuses = false;
      notifyListeners();

      try {
        await fetchMyBuses(cid: cid, token: token, forceRefresh: true);
      } catch (_) {}

      return BusSubmissionOutcome(
        success: true,
        message: _lastSubmissionSuccessMessage!,
        busId: response.busId ?? resolvedBusId,
      );
    } on UnauthorizedApiException catch (e) {
      _submissionError = e.message;
      notifyListeners();
      return BusSubmissionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BusApiException catch (e) {
      _submissionError = e.message;
      notifyListeners();
      return BusSubmissionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg = 'Something went wrong while updating. Please try again.';
      _submissionError = msg;
      notifyListeners();
      return const BusSubmissionOutcome(
        success: false,
        message: msg,
      );
    } finally {
      finishListingSubmission();
    }
  }

  /// Forces a fresh API `2516` fetch of the authenticated Owner's registered
  /// buses without discarding valid existing data while loading.
  Future<bool> refreshMyBuses({
    String? cid,
    String? token,
  }) {
    return fetchMyBuses(
      cid: cid,
      token: token,
      forceRefresh: true,
    );
  }

  /// Fetches all buses belonging to the authenticated Owner (`type: 2516`).
  /// Retains previously loaded buses on transient errors and sets unauthorized
  /// flags cleanly when session credentials are missing or rejected.
  Future<bool> fetchMyBuses({
    String? cid,
    String? token,
    bool forceRefresh = false,
  }) async {
    if (_myBusesInFlight != null &&
        (!forceRefresh || _isMyBusesInFlightForced)) {
      return _myBusesInFlight!;
    }
    if (_hasLoadedMyBuses && _myBusesError == null && !forceRefresh) {
      return true;
    }

    final int requestEpoch = ++_myBusesRequestEpoch;
    _isMyBusesInFlightForced = forceRefresh;
    final future = _performFetchMyBuses(
      requestEpoch: requestEpoch,
      cid: cid,
      token: token,
    );
    _myBusesInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_myBusesInFlight, future)) {
        _myBusesInFlight = null;
        _isMyBusesInFlightForced = false;
      }
    }
  }

  Future<bool> _performFetchMyBuses({
    required int requestEpoch,
    String? cid,
    String? token,
  }) async {
    final bool hasExisting = _myBuses.isNotEmpty || _hasLoadedMyBuses;
    _isMyBusesLoading = true;
    _isMyBusesRefreshing = hasExisting;
    _myBusesError = null;
    _myBusesUnauthorized = false;
    notifyListeners();

    try {
      final response = await BusApiService.fetchMyBuses(
        cid: cid,
        token: token,
      );

      if (_myBusesRequestEpoch != requestEpoch) {
        return false;
      }

      if (response.error) {
        final bool isUnauthorized =
            AuthProvider.isUnauthorizedErrorMessage(response.errorMsg);
        _myBusesUnauthorized = isUnauthorized;
        _myBusesError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load your buses. Please try again.';
        if (isUnauthorized) {
          _myBuses = const <BusSummaryItem>[];
          _myBusesCount = 0;
          _hasLoadedMyBuses = false;
        }
        return false;
      }

      _myBuses = response.data;
      _myBusesCount = response.count;
      _hasLoadedMyBuses = true;
      _myBusesError = null;
      _myBusesUnauthorized = false;
      return true;
    } on UnauthorizedApiException catch (e) {
      if (_myBusesRequestEpoch != requestEpoch) {
        return false;
      }
      _myBusesUnauthorized = true;
      _myBusesError = e.message;
      _myBuses = const <BusSummaryItem>[];
      _myBusesCount = 0;
      _hasLoadedMyBuses = false;
      return false;
    } on BusApiException catch (e) {
      if (_myBusesRequestEpoch != requestEpoch) {
        return false;
      }
      _myBusesError = e.message;
      return false;
    } catch (_) {
      if (_myBusesRequestEpoch != requestEpoch) {
        return false;
      }
      _myBusesError = 'Unable to load your buses right now. Please try again.';
      return false;
    } finally {
      if (_myBusesRequestEpoch == requestEpoch) {
        _isMyBusesLoading = false;
        _isMyBusesRefreshing = false;
        notifyListeners();
      }
    }
  }

  /// Clears cached Owner fleet data (and optionally drafts) on logout/expiry.
  void clearAuthenticatedOwnerState({bool resetForm = true}) {
    _myBuses = const <BusSummaryItem>[];
    _myBusesCount = 0;
    _isMyBusesLoading = false;
    _isMyBusesRefreshing = false;
    _myBusesError = null;
    _myBusesUnauthorized = false;
    _hasLoadedMyBuses = false;
    _myBusesInFlight = null;
    _myBusesRequestEpoch++;
    _isBusDetailLoading = false;
    _busDetailError = null;
    _loadedBusDetail = null;
    _togglingStatusBusIds.clear();
    _deletingBusIds.clear();
    if (resetForm) {
      resetListingForm();
    } else {
      notifyListeners();
    }
  }

  /// Fetches complete bus details (`type: 2514`) for one valid backend [busId].
  Future<BusDetailData?> fetchBusDetails(
    String busId, {
    String? cid,
  }) async {
    _isBusDetailLoading = true;
    _busDetailError = null;
    notifyListeners();

    try {
      final response = await BusApiService.fetchBusDetails(busId, cid: cid);
      if (response.error || response.data == null) {
        _busDetailError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load bus details.';
        return null;
      }
      _loadedBusDetail = response.data;
      _busDetailError = null;
      return response.data;
    } on BusApiException catch (e) {
      _busDetailError = e.message;
      return null;
    } catch (_) {
      _busDetailError = 'Unable to load bus details right now.';
      return null;
    } finally {
      _isBusDetailLoading = false;
      notifyListeners();
    }
  }

  /// Populates the three-step Owner edit form directly from a verified
  /// API `2514` [BusDetailData] payload, mapping numeric IDs back to labels
  /// and keeping remote media URLs separate from local files.
  void loadBusDetailForEdit(BusDetailData detail) {
    loadExistingBusForEdit(
      busId: detail.id,
      busName: detail.busName,
      busNumber: detail.busNumber,
      category: detail.resolvedCategoryLabel,
      seats: detail.seats?.toString() ?? '',
      acType: detail.resolvedAcTypeLabel,
      seatingLayout: detail.resolvedSeatingLayoutLabel,
      fuelType: detail.resolvedFuelTypeLabel,
      pricePerKm: detail.pricePerKm,
      city: detail.city,
      state: detail.state,
      year: detail.year?.toString() ?? '',
      description: detail.description,
      listingStatus: detail.resolvedStatusLabel,
      amenities: detail.resolvedAmenityLabels,
      remoteCoverUrl: detail.coverPhotoUrl,
      remoteGalleryUrls: detail.galleryUrls,
      remoteRcUrl: detail.rcDocUrl,
      remotePermitUrl: detail.permitDocUrl,
      remoteFcUrl: detail.fcDocUrl,
    );
  }

  /// Loads API `2508` dropdown labels and API `2514` bus details before
  /// opening [ListVehicleScreen] in edit mode (`API 2513`).
  Future<bool> prepareEditForBus(
    String busId, {
    String? cid,
  }) async {
    await loadDropdownMasterList(cid: cid);
    final detail = await fetchBusDetails(busId, cid: cid);
    if (detail == null) return false;
    loadBusDetailForEdit(detail);
    return true;
  }

  /// Toggles an Owner bus between Active (`1`) and Paused (`2`) via API `2517`
  /// and refreshes API `2516` only after backend confirmation.
  Future<BusSubmissionOutcome> toggleOwnerBusStatus(
    BusSummaryItem bus, {
    String? cid,
    String? token,
  }) async {
    final resolvedId = bus.id.trim();
    if (bus.isUnderMaintenance) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Under Maintenance buses cannot toggle Active/Paused status.',
      );
    }
    if (_togglingStatusBusIds.contains(resolvedId) ||
        _deletingBusIds.contains(resolvedId)) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Another bus update is already in progress.',
      );
    }

    _togglingStatusBusIds.add(resolvedId);
    notifyListeners();
    try {
      final BusStatusToggleResponseModel response =
          await BusApiService.toggleBusStatus(
        cid: cid,
        token: token,
        busId: resolvedId,
      );
      if (response.error) {
        final unauthorized =
            AuthProvider.isUnauthorizedErrorMessage(response.errorMsg);
        return BusSubmissionOutcome(
          success: false,
          unauthorized: unauthorized,
          message: response.errorMsg.isNotEmpty
              ? response.errorMsg
              : 'Unable to update bus status.',
        );
      }

      _hasLoadedMyBuses = false;
      try {
        await fetchMyBuses(cid: cid, token: token, forceRefresh: true);
      } catch (_) {}

      final fallbackLabel = bus.isPaused ? 'Active' : 'Paused';
      return BusSubmissionOutcome(
        success: true,
        message: response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Status updated to ${response.statusName.isNotEmpty ? response.statusName : fallbackLabel}',
        busId: resolvedId,
      );
    } on UnauthorizedApiException catch (e) {
      return BusSubmissionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BusApiException catch (e) {
      return BusSubmissionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Unable to update bus status right now. Please try again.',
      );
    } finally {
      _togglingStatusBusIds.remove(resolvedId);
      notifyListeners();
    }
  }

  /// Compatibility wrapper delegating Active/Paused toggles to API `2517`.
  Future<BusSubmissionOutcome> updateOwnerBusStatus(
    BusSummaryItem bus,
    String nextStatusLabel, {
    String? cid,
    String? token,
  }) async {
    if (nextStatusLabel.trim().toLowerCase().contains('maintenance')) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Under Maintenance is not supported by quick status toggle.',
      );
    }
    return toggleOwnerBusStatus(bus, cid: cid, token: token);
  }

  /// Soft-deletes an Owner bus via API `2518` and removes it from the UI
  /// strictly through a fresh API `2516` fleet reload after backend confirmation.
  Future<BusSubmissionOutcome> deleteOwnerBus(
    BusSummaryItem bus, {
    String? cid,
    String? token,
  }) async {
    final resolvedId = bus.id.trim();
    if (_deletingBusIds.contains(resolvedId) ||
        _togglingStatusBusIds.contains(resolvedId)) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Another bus action is already in progress.',
      );
    }

    _deletingBusIds.add(resolvedId);
    notifyListeners();
    try {
      final response = await BusApiService.deleteBus(
        cid: cid,
        token: token,
        busId: resolvedId,
      );
      if (response.error) {
        final unauthorized =
            AuthProvider.isUnauthorizedErrorMessage(response.errorMsg);
        return BusSubmissionOutcome(
          success: false,
          unauthorized: unauthorized,
          message: response.errorMsg.isNotEmpty
              ? response.errorMsg
              : 'Unable to delete bus listing.',
        );
      }

      _hasLoadedMyBuses = false;
      try {
        await fetchMyBuses(cid: cid, token: token, forceRefresh: true);
      } catch (_) {}

      return BusSubmissionOutcome(
        success: true,
        message:
            response.errorMsg.isNotEmpty ? response.errorMsg : 'Bus removed',
        busId: resolvedId,
      );
    } on UnauthorizedApiException catch (e) {
      return BusSubmissionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BusApiException catch (e) {
      return BusSubmissionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      return const BusSubmissionOutcome(
        success: false,
        message: 'Unable to delete bus listing right now. Please try again.',
      );
    } finally {
      _deletingBusIds.remove(resolvedId);
      notifyListeners();
    }
  }

  List<Map<String, String>> get photos =>
      List<Map<String, String>>.unmodifiable(_photos);
  Set<String> get selectedAmenities => Set<String>.unmodifiable(_selectedAmenities);
  List<String> get orderedSelectedAmenities => amenityOptions
      .where(_selectedAmenities.contains)
      .toList(growable: false);
  String get amenitiesSummaryText =>
      formatAmenitiesSummary(_selectedAmenities);

  static String formatAmenitiesSummary(Iterable<String> selected) {
    final normalized = selected
        .map((e) => e.trim())
        .where((e) => amenityOptions.contains(e))
        .toSet();
    final ordered = amenityOptions
        .where(normalized.contains)
        .toList(growable: false);
    if (ordered.isEmpty) return 'Select Amenities';
    if (ordered.length <= 3) return ordered.join(', ');
    return '${ordered.take(3).join(', ')} +${ordered.length - 3}';
  }

  bool get confirmedAccuracy => _confirmedAccuracy;
  Set<String> get uploadedDocuments => Set<String>.unmodifiable(_uploadedDocuments);
  bool get isSubmitting => _isSubmitting;

  void setCurrentStep(int step) {
    final clamped = step.clamp(1, 3);
    if (_currentStep == clamped) return;
    _currentStep = clamped;
    notifyListeners();
  }

  void setVehicleCategory(String category) {
    final changed = _vehicleCategory != category || !_hasEditedVehicleCategory;
    if (!changed) return;
    _vehicleCategory = category;
    _hasEditedVehicleCategory = true;
    notifyListeners();
  }

  void setVehicleType(String type) => setVehicleCategory(type);

  void setSeatingCapacity(String value) {
    if (_seatingCapacity == value) return;
    _seatingCapacity = value;
    notifyListeners();
  }

  void setAcType(String value) {
    if (_acType == value) return;
    _acType = value;
    notifyListeners();
  }

  void setSeatingLayout(String value) {
    if (_seatingLayout == value) return;
    _seatingLayout = value;
    notifyListeners();
  }

  void setFuelType(String value) {
    if (_fuelType == value) return;
    _fuelType = value;
    notifyListeners();
  }

  void setPricePerKm(String value) {
    if (_pricePerKm == value) return;
    _pricePerKm = value;
    notifyListeners();
  }

  void setBaseCity(String value) {
    if (_baseCity == value) return;
    _baseCity = value;
    notifyListeners();
  }

  void setState(String value) {
    if (_state == value) return;
    _state = value;
    notifyListeners();
  }

  void setMfgYear(String value) {
    if (_mfgYear == value) return;
    _mfgYear = value;
    notifyListeners();
  }

  void setVehicleDescription(String value) {
    if (_vehicleDescription == value) return;
    _vehicleDescription = value;
    notifyListeners();
  }

  void setListingStatus(String status) {
    final trimmed = status.trim();
    if (trimmed.isEmpty || _listingStatus == trimmed) return;
    _listingStatus = trimmed;
    notifyListeners();
  }

  void _sortPhotosBySlotOrder() {
    final cover = coverPhoto;
    final gallery = galleryPhotos;
    _photos
      ..clear()
      ..addAll([
        ?cover,
        ...gallery,
      ]);
  }

  String _nextGalleryLabel() {
    final usedLabels = galleryPhotos
        .map((p) => (p['label'] ?? '').trim().toLowerCase())
        .where((l) => l.isNotEmpty)
        .toSet();
    int idx = 1;
    while (usedLabels.contains('gallery $idx')) {
      idx++;
    }
    return 'Gallery $idx';
  }

  bool setCoverPhoto(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || isBundledAssetPath(trimmed)) return false;
    _photos.removeWhere((p) => _slotForPhoto(p) == coverPhotoSlot);
    _photos.add({
      'slot': coverPhotoSlot,
      'label': 'Cover Photo',
      'path': trimmed,
    });
    _sortPhotosBySlotOrder();
    notifyListeners();
    return true;
  }

  void clearCoverPhoto() {
    final before = _photos.length;
    _photos.removeWhere((p) => _slotForPhoto(p) == coverPhotoSlot);
    if (_photos.length != before) {
      _sortPhotosBySlotOrder();
      notifyListeners();
    }
  }

  bool addGalleryPhoto(String path, {String? label}) {
    final trimmed = path.trim();
    if (trimmed.isEmpty ||
        isBundledAssetPath(trimmed) ||
        galleryPhotos.length >= maxGalleryPhotos) {
      return false;
    }
    _photos.add({
      'slot': galleryPhotoSlot,
      'label': (label != null && label.trim().isNotEmpty)
          ? label.trim()
          : _nextGalleryLabel(),
      'path': trimmed,
    });
    _sortPhotosBySlotOrder();
    notifyListeners();
    return true;
  }

  bool replaceGalleryPhotoAt(int galleryIndex, String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || isBundledAssetPath(trimmed)) return false;
    final gallery = galleryPhotos;
    if (galleryIndex < 0 || galleryIndex >= gallery.length) return false;
    final target = gallery[galleryIndex];
    final rawIndex = _photos.indexWhere((p) => identical(p, target));
    if (rawIndex < 0) return false;
    final existingLabel = (target['label'] ?? '').trim();
    _photos[rawIndex] = {
      'slot': galleryPhotoSlot,
      'label': existingLabel.isEmpty ? _nextGalleryLabel() : existingLabel,
      'path': trimmed,
    };
    _sortPhotosBySlotOrder();
    notifyListeners();
    return true;
  }

  void removeGalleryPhotoAt(int galleryIndex) {
    final gallery = galleryPhotos;
    if (galleryIndex < 0 || galleryIndex >= gallery.length) return;
    final target = gallery[galleryIndex];
    _photos.removeWhere((p) => identical(p, target));
    _sortPhotosBySlotOrder();
    notifyListeners();
  }

  /// Validates and applies a picked vehicle image to Main Cover Photo or
  /// Gallery / 360° Exterior Photos (replacing item at [galleryIndex] when set).
  String? validateAndSetVehiclePhoto({
    required String slot,
    required String fileNameOrPath,
    required int? fileSizeBytes,
    String? galleryLabel,
    int? galleryIndex,
  }) {
    final error = FormValidationHelper.validateVehiclePhotoFile(
      fileNameOrPath: fileNameOrPath,
      fileSizeBytes: fileSizeBytes,
    );
    if (error != null) {
      return error;
    }

    if (slot == coverPhotoSlot) {
      if (!setCoverPhoto(fileNameOrPath)) {
        return 'Unable to set cover photo.';
      }
      return null;
    }
    if (galleryIndex != null) {
      if (!replaceGalleryPhotoAt(galleryIndex, fileNameOrPath)) {
        return 'Unable to replace gallery photo.';
      }
      return null;
    }
    if (galleryPhotos.length >= maxGalleryPhotos) {
      return 'Maximum of $maxGalleryPhotos gallery photos allowed.';
    }
    if (!addGalleryPhoto(fileNameOrPath, label: galleryLabel)) {
      return 'Unable to add gallery photo.';
    }
    return null;
  }

  static String? _resolveCanonicalAmenity(String raw) {
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty) return null;
    for (final option in amenityOptions) {
      if (option.toLowerCase() == lower) {
        return option;
      }
    }
    return null;
  }

  void toggleAmenity(String amenity) {
    final canonical = _resolveCanonicalAmenity(amenity);
    if (canonical == null) return;
    if (_selectedAmenities.contains(canonical)) {
      _selectedAmenities.remove(canonical);
    } else {
      _selectedAmenities.add(canonical);
    }
    notifyListeners();
  }

  void setSelectedAmenities(Iterable<String> amenities) {
    final filtered = amenities
        .map(_resolveCanonicalAmenity)
        .whereType<String>()
        .toSet();
    if (setEquals(_selectedAmenities, filtered)) return;
    _selectedAmenities
      ..clear()
      ..addAll(filtered);
    notifyListeners();
  }

  void clearSelectedAmenities() {
    setSelectedAmenities(const <String>[]);
  }

  void toggleConfirmedAccuracy() {
    _confirmedAccuracy = !_confirmedAccuracy;
    notifyListeners();
  }

  void removeUploadedDocument(String docKey) {
    final removedSet = _uploadedDocuments.remove(docKey);
    final removedName = _uploadedDocumentNames.remove(docKey) != null;
    final removedDoc = _selectedDocuments.remove(docKey) != null;
    final removedFlag = _locallyReplacedDocuments.remove(docKey);
    if (removedSet || removedName || removedDoc || removedFlag) {
      notifyListeners();
    }
  }
}
