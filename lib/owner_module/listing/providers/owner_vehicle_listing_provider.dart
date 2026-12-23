import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:true_travels/features/common/services/firestore_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';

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
      extension == 'jpg' || extension == 'jpeg' || extension == 'png';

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

/// Manages Owner vehicle listing flow state and workspace listing/enquiry actions.
class OwnerVehicleListingProvider extends ChangeNotifier {
  static const List<String> vehicleTypeOptions = [
    'Luxury Bus',
    'Traveler',
    'Coach Van',
    'Urbania',
  ];

  /// Confirmed mapping from Owner Vehicle Type dropdown values to
  /// Traveller-facing category names.
  static const Map<String, String> ownerToTravellerCategoryMap = {
    'Luxury Bus': 'Bus',
    'Traveler': 'Tempo Traveller',
    'Coach Van': 'Van',
    'Urbania': 'Urbania',
  };

  /// Maps an Owner vehicle type (including legacy mock/saved values) to the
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
      case 'tourist bus':
      case 'tour bus':
      case 'mini bus':
        return 'Bus';
      case 'tempo traveller':
        return 'Tempo Traveller';
      case 'van':
      case 'luxury van':
      case 'traveller van':
        return 'Van';
      default:
        return null;
    }
  }

  static const List<String> seatingCapacityOptions = [
    '12 Seats',
    '14 Seats',
    '17 Seats',
    '21 Seats',
    '32 Seats',
  ];

  static const List<String> mfgYearOptions = [
    '2020',
    '2021',
    '2022',
    '2023',
    '2024',
    '2025',
  ];

  static const List<String> luggageSpaceOptions = ['Yes', 'No'];

  static const List<String> fuelTypeOptions = [
    'Diesel',
    'Petrol',
    'CNG',
    'Electric',
    'Other',
  ];

  static const List<String> seatingConfigurationOptions = [
    'Seater',
    'Sleeper',
    'Semi-Sleeper',
    'Other',
  ];

  static const List<String> seatingLayoutOptions = [
    '2+2',
    '2+1',
    '3+2',
  ];

  static const List<String> acFacilityTypeOptions = [
    'Single Chiller',
    'Dual Chiller',
    'Other',
  ];

  static const List<String> extraAmenityOptions = [
    'GPS Tracker',
    'First Aid Box',
    'Water Bottle Holder',
    'Reading Light',
    'Fire Extinguisher',
  ];

  static const List<String> amenityOptions = [
    'AC',
    'Reclining',
    'Music',
    'TV',
    'Wi-Fi',
    'Charging',
    'GPS Tracker',
    'First Aid Box',
    'Water Bottle Holder',
    'Reading Light',
    'Fire Extinguisher',
  ];

  static const int minMfgYear = 2010;

  static const Map<String, String> backendFieldToUiKeyMap = {
    'vehicle_type_id': 'vehicle_type',
    'vehicle_type': 'vehicle_type',
    'vehicle_name': 'vehicle_name',
    'reg_number': 'reg_number',
    'seating_capacity': 'seating_capacity',
    'mfg_year': 'mfg_year',
    'luggage_space': 'luggage_space',
    'photos': 'photos',
    'service_area': 'service_area',
    'service_districts': 'service_area',
    'trip_types': 'trip_types',
    'rc': 'doc_rc',
    'rc_certificate': 'doc_rc',
    'insurance': 'doc_insurance',
    'insurance_certificate': 'doc_insurance',
    'fitness': 'doc_fitness',
    'permit': 'doc_permit',
    'puc': 'doc_puc',
  };

  // Multi-step ListVehicleScreen state
  int _currentStep = 1;
  String _vehicleType = '';
  bool _hasEditedVehicleType = false;
  String _seatingCapacity = '';
  String _mfgYear = '';
  String _luggageSpace = '';
  String _fuelType = '';
  String _customFuelType = '';
  String _seatingConfiguration = '';
  String _customSeatingConfiguration = '';
  String _seatingLayout = '';
  String _acFacilityType = '';
  String _customAcFacilityType = '';
  String _vehicleDescription = '';
  final List<Map<String, String>> _photos = [
    {
      'slot': exteriorPhotoSlot,
      'label': 'Exterior',
      'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
    },
    {
      'slot': interiorPhotoSlot,
      'label': 'Interior',
      'path':
          'Assets/traveller_module/my_enqury_Assets/example_bus_image_1.jpg',
    },
  ];
  final Set<String> _selectedAmenities = {'Reclining'};
  final List<String> _serviceDistricts = ['Coimbatore', 'Ooty'];
  final Set<String> _selectedTripTypes = {
    'One Way',
    'Round Trip',
    'Outstation',
  };
  bool _confirmedAccuracy = false;
  final Set<String> _uploadedDocuments = <String>{};
  final Map<String, String> _uploadedDocumentNames = {};
  final Map<String, VehicleDocumentFile> _selectedDocuments = {};

  // Button-click validation state (updated only when action buttons are clicked)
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
  String get vehicleType => _vehicleType;
  bool get hasEditedVehicleType => _hasEditedVehicleType;
  bool get isPresetVehicleType =>
      vehicleTypeOptions.contains(_vehicleType.trim());
  String? get mappedTravellerCategory =>
      mapOwnerVehicleTypeToTravellerCategory(_vehicleType);
  String get seatingCapacity => _seatingCapacity;
  String get mfgYear => _mfgYear;
  String get luggageSpace => _luggageSpace;
  String get fuelType => _fuelType;
  String get customFuelType => _customFuelType;
  bool get isOtherFuelType => _fuelType == 'Other';
  String get resolvedFuelType =>
      isOtherFuelType ? _customFuelType.trim() : _fuelType.trim();

  String get seatingConfiguration => _seatingConfiguration;
  String get customSeatingConfiguration => _customSeatingConfiguration;
  bool get isOtherSeatingConfiguration => _seatingConfiguration == 'Other';
  String get resolvedSeatingConfiguration => isOtherSeatingConfiguration
      ? _customSeatingConfiguration.trim()
      : _seatingConfiguration.trim();

  String get seatingLayout => _seatingLayout;

  String get acFacilityType => _acFacilityType;
  String get customAcFacilityType => _customAcFacilityType;
  bool get isOtherAcFacilityType => _acFacilityType == 'Other';
  bool get hasAcAmenitySelected =>
      _selectedAmenities.any((a) => a.trim().toLowerCase() == 'ac');
  bool get hasValidAcFacilityType {
    if (!acFacilityTypeOptions.contains(_acFacilityType)) return false;
    if (_acFacilityType == 'Other') {
      return _customAcFacilityType.trim().isNotEmpty;
    }
    return true;
  }

  bool get shouldShowAcFacilityTypeInStep1 => hasAcAmenitySelected;
  String get resolvedAcFacilityType {
    if (!hasAcAmenitySelected) return '';
    return isOtherAcFacilityType
        ? _customAcFacilityType.trim()
        : _acFacilityType.trim();
  }
  int? get seatingCapacityInt => parseSeatingCapacityInt(_seatingCapacity);
  int? get mfgYearInt => parseMfgYearInt(_mfgYear);
  String? get normalizedLuggageSpace => normalizeLuggageSpace(_luggageSpace);
  String get vehicleDescription => _vehicleDescription;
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

  String? get vehicleTypeError {
    if (!_hasEditedVehicleType) return null;
    final trimmed = _vehicleType.trim();
    if (trimmed.isEmpty || trimmed == 'Select Vehicle') {
      return 'Enter or select a vehicle type';
    }
    return null;
  }

  String? get seatingCapacityError =>
      seatingCapacityInt == null ? 'Enter a positive integer' : null;

  String? get mfgYearError =>
      mfgYearInt == null ? 'Enter year ($minMfgYear-${DateTime.now().year})' : null;

  String? get luggageSpaceError =>
      normalizedLuggageSpace == null ? 'Enter Yes or No' : null;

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

  static String? normalizeLuggageSpace(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized == 'yes') return 'yes';
    if (normalized == 'no') return 'no';
    return null;
  }

  /// Evaluates Step 1 mandatory fields without mutating UI error state.
  /// All six Step 1 fields (`vehicle_type`, `vehicle_name`, `reg_number`,
  /// `seating_capacity`, `mfg_year`, `luggage_space`) are mandatory.
  Map<String, String> computeStep1FieldErrors({
    required String vehicleName,
    required String regNumber,
    bool requireSelectedVehicleType = true,
    int? maxYear,
  }) {
    final Map<String, String> errors = <String, String>{};
    final trimmedType = _vehicleType.trim();
    if ((requireSelectedVehicleType || _hasEditedVehicleType) &&
        (trimmedType.isEmpty || trimmedType == 'Select Vehicle')) {
      errors['vehicle_type'] = 'Enter or select a vehicle type';
    }
    if (vehicleName.trim().isEmpty) {
      errors['vehicle_name'] = 'Enter vehicle name / model';
    }
    if (regNumber.trim().isEmpty) {
      errors['reg_number'] = 'Enter registration number';
    } else if (!FormValidationHelper.isValidIndianVehicleRegNumber(regNumber)) {
      errors['reg_number'] = 'Enter valid reg. number (e.g. TN 38 AB 4567)';
    }
    if (seatingCapacityInt == null) {
      errors['seating_capacity'] = 'Enter a positive integer';
    }
    final trimmedYear = _mfgYear.trim();
    final upperBound = maxYear ?? DateTime.now().year;
    if (parseMfgYearInt(trimmedYear, maxYear: upperBound) == null) {
      errors['mfg_year'] = 'Enter year ($minMfgYear-$upperBound)';
    }
    final trimmedLuggage = _luggageSpace.trim();
    if (normalizeLuggageSpace(trimmedLuggage) == null) {
      errors['luggage_space'] = 'Enter Yes or No';
    }
    if (!fuelTypeOptions.contains(_fuelType)) {
      errors['fuel_type'] = 'Select fuel type';
    } else if (_fuelType == 'Other' && _customFuelType.trim().isEmpty) {
      errors['custom_fuel_type'] = 'Enter your vehicle fuel type';
    }
    if (!seatingConfigurationOptions.contains(_seatingConfiguration)) {
      errors['seating_configuration'] = 'Select seating configuration';
    } else if (_seatingConfiguration == 'Other' &&
        _customSeatingConfiguration.trim().isEmpty) {
      errors['custom_seating_configuration'] = 'Enter seating configuration';
    }
    if (!seatingLayoutOptions.contains(_seatingLayout)) {
      errors['seating_layout'] = 'Select seating layout';
    }
    if (hasAcAmenitySelected) {
      if (!acFacilityTypeOptions.contains(_acFacilityType)) {
        errors['ac_facility_type'] = 'Select AC facility type';
      } else if (_acFacilityType == 'Other' &&
          _customAcFacilityType.trim().isEmpty) {
        errors['custom_ac_facility_type'] = 'Enter AC facility type';
      }
    }
    return errors;
  }

  String? validateStep1Fields({
    required String vehicleName,
    required String regNumber,
    bool requireSelectedVehicleType = false,
    int? maxYear,
  }) {
    final errors = computeStep1FieldErrors(
      vehicleName: vehicleName,
      regNumber: regNumber,
      requireSelectedVehicleType: requireSelectedVehicleType,
      maxYear: maxYear,
    );
    if (errors.isEmpty) return null;
    if (errors.containsKey('vehicle_type')) {
      return 'Please select or enter a vehicle type.';
    }
    if (errors.containsKey('vehicle_name')) {
      return 'Please enter vehicle name or model.';
    }
    if (errors.containsKey('reg_number')) {
      return regNumber.trim().isEmpty
          ? 'Please enter registration number.'
          : 'Please enter a valid registration number (e.g. TN 38 AB 4567).';
    }
    if (errors.containsKey('seating_capacity')) {
      return 'Seating capacity must be a positive integer.';
    }
    final upperBound = maxYear ?? DateTime.now().year;
    if (errors.containsKey('mfg_year')) {
      return 'Manufacturing year must be between $minMfgYear and $upperBound.';
    }
    if (errors.containsKey('luggage_space')) {
      return 'Luggage space must be Yes or No.';
    }
    if (errors.containsKey('fuel_type')) {
      return 'Please select fuel type.';
    }
    if (errors.containsKey('custom_fuel_type')) {
      return 'Please enter your vehicle fuel type.';
    }
    if (errors.containsKey('seating_configuration')) {
      return 'Please select seating configuration.';
    }
    if (errors.containsKey('custom_seating_configuration')) {
      return 'Please enter seating configuration.';
    }
    if (errors.containsKey('seating_layout')) {
      return 'Please select seating layout.';
    }
    if (errors.containsKey('ac_facility_type')) {
      return 'Please select AC facility type.';
    }
    if (errors.containsKey('custom_ac_facility_type')) {
      return 'Please enter AC facility type.';
    }
    return 'Please fill in all required vehicle details (*).';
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
      requireSelectedVehicleType: true,
      maxYear: maxYear,
    );
    _step1FieldErrors = errors;
    _step1InvalidFields = errors.keys.toSet();
    _step1ValidationError = errors.isEmpty
        ? null
        : validateStep1Fields(
            vehicleName: vehicleName,
            regNumber: regNumber,
            requireSelectedVehicleType: true,
            maxYear: maxYear,
          );
    notifyListeners();
    return errors.isEmpty;
  }

  /// Evaluates Step 2 mandatory fields without mutating UI error state.
  /// Requires Exterior Photo, Interior Photo, Service Area, and Trip Types.
  static const int maxVehiclePhotos = 5;
  static const String exteriorPhotoSlot = 'exterior';
  static const String interiorPhotoSlot = 'interior';
  static const String additionalPhotoSlot = 'additional';

  static String slotForPhoto(Map<String, String> photo) {
    final explicitSlot = (photo['slot'] ?? '').trim().toLowerCase();
    if (explicitSlot == exteriorPhotoSlot ||
        explicitSlot == interiorPhotoSlot ||
        explicitSlot == additionalPhotoSlot) {
      return explicitSlot;
    }
    final label = (photo['label'] ?? '').trim().toLowerCase();
    if (label == 'exterior') return exteriorPhotoSlot;
    if (label == 'interior') return interiorPhotoSlot;
    return additionalPhotoSlot;
  }

  static String _slotForPhoto(Map<String, String> photo) =>
      slotForPhoto(photo);

  Map<String, String>? get exteriorPhoto {
    for (final photo in _photos) {
      if (_slotForPhoto(photo) == exteriorPhotoSlot &&
          (photo['path'] ?? '').trim().isNotEmpty) {
        return photo;
      }
    }
    return null;
  }

  Map<String, String>? get interiorPhoto {
    for (final photo in _photos) {
      if (_slotForPhoto(photo) == interiorPhotoSlot &&
          (photo['path'] ?? '').trim().isNotEmpty) {
        return photo;
      }
    }
    return null;
  }

  List<Map<String, String>> get additionalPhotos => _photos
      .where(
        (photo) =>
            _slotForPhoto(photo) == additionalPhotoSlot &&
            (photo['path'] ?? '').trim().isNotEmpty,
      )
      .toList(growable: false);

  bool get hasExteriorPhoto => exteriorPhoto != null;
  bool get hasInteriorPhoto => interiorPhoto != null;

  /// Additional photos and Amenities are optional and never block progression.
  Map<String, String> computeStep2FieldErrors() {
    final Map<String, String> errors = <String, String>{};
    final hasExt = hasExteriorPhoto;
    final hasInt = hasInteriorPhoto;
    if (!hasExt && !hasInt) {
      errors['photos'] = 'Please add both Exterior and Interior photos.';
    } else if (!hasExt) {
      errors['photos'] = 'Please add an Exterior vehicle photo.';
    } else if (!hasInt) {
      errors['photos'] = 'Please add an Interior vehicle photo.';
    }
    if (_serviceDistricts.isEmpty) {
      errors['service_area'] = 'Please add at least one service area.';
    }
    if (_selectedTripTypes.isEmpty) {
      errors['trip_types'] = 'Please select at least one trip type.';
    }
    if (hasAcAmenitySelected && !hasValidAcFacilityType) {
      errors['ac_facility_type'] = _acFacilityType == 'Other'
          ? 'Please enter your AC facility type.'
          : 'Please select an AC facility type.';
    }
    return errors;
  }

  /// Additional photos and Amenities are optional and never block progression.
  Set<String> computeStep2InvalidFields() =>
      computeStep2FieldErrors().keys.toSet();

  /// Validates Step 2 on Next button click and updates red borders only then.
  bool validateStep2OnSubmit() {
    final errors = computeStep2FieldErrors();
    _step2FieldErrors = errors;
    _step2InvalidFields = errors.keys.toSet();
    if (errors.containsKey('photos')) {
      _step2ValidationError = errors['photos'];
    } else if (errors.containsKey('service_area')) {
      _step2ValidationError = errors['service_area'];
    } else if (errors.containsKey('trip_types')) {
      _step2ValidationError = errors['trip_types'];
    } else if (errors.containsKey('ac_facility_type')) {
      _step2ValidationError = errors['ac_facility_type'];
    } else {
      _step2ValidationError = null;
    }
    notifyListeners();
    return errors.isEmpty;
  }

  /// Evaluates Step 3 mandatory and conditional documents without mutating UI state.
  /// RC, Insurance Certificate, and Fitness Certificate are mandatory.
  /// Permit and PUC ("If Required") remain optional unless their condition flags
  /// (`isPermitRequired`, `isPucRequired`) are true.
  Set<String> computeStep3InvalidFields({
    bool isPermitRequired = false,
    bool isPucRequired = false,
  }) {
    final Set<String> invalid = <String>{};
    if (!_uploadedDocuments.contains('rc')) {
      invalid.add('doc_rc');
    }
    if (!_uploadedDocuments.contains('insurance')) {
      invalid.add('doc_insurance');
    }
    if (!_uploadedDocuments.contains('fitness')) {
      invalid.add('doc_fitness');
    }
    if (isPermitRequired && !_uploadedDocuments.contains('permit')) {
      invalid.add('doc_permit');
    }
    if (isPucRequired && !_uploadedDocuments.contains('puc')) {
      invalid.add('doc_puc');
    }
    return invalid;
  }

  /// Validates Step 3 on Submit for Review click. Submission also requires
  /// [_confirmedAccuracy] to be checked.
  bool validateStep3OnSubmit({
    bool isPermitRequired = false,
    bool isPucRequired = false,
  }) {
    if (!_confirmedAccuracy) {
      _step3InvalidFields = computeStep3InvalidFields(
        isPermitRequired: isPermitRequired,
        isPucRequired: isPucRequired,
      );
      _step3ValidationError =
          'Please confirm that your vehicle information and documents are accurate.';
      notifyListeners();
      return false;
    }

    final invalid = computeStep3InvalidFields(
      isPermitRequired: isPermitRequired,
      isPucRequired: isPucRequired,
    );
    _step3InvalidFields = invalid;
    if (invalid.isNotEmpty) {
      _step3ValidationError =
          'Please upload all required verification documents (*).';
    } else {
      _step3ValidationError = null;
    }
    notifyListeners();
    return invalid.isEmpty;
  }

  /// Validates Step 3, then verifies Step 1 and Step 2 remain complete before
  /// allowing final review handoff. Returns `null` when all steps are valid,
  /// otherwise returns the failing step number (`3`, `1`, or `2`).
  int? validateAllStepsForReviewSubmit({
    required String vehicleName,
    required String regNumber,
    bool isPermitRequired = false,
    bool isPucRequired = false,
    int? maxYear,
  }) {
    if (!validateStep3OnSubmit(
      isPermitRequired: isPermitRequired,
      isPucRequired: isPucRequired,
    )) {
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

  /// Acquires an in-flight submission guard to prevent duplicate submit taps.
  bool beginListingSubmission() {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    notifyListeners();
    return true;
  }

  /// Releases the in-flight submission guard.
  void finishListingSubmission() {
    if (!_isSubmitting) return;
    _isSubmitting = false;
    notifyListeners();
  }

  /// Validates and stores an actual document picked via camera, gallery, or file browser.
  /// Returns `null` on success; returns an error message without altering any
  /// existing document state when validation fails or file cannot be read.
  String? applyPickedDocument(String docKey, PickedDocumentData picked) {
    if (picked.readError != null && picked.readError!.trim().isNotEmpty) {
      return picked.readError;
    }

    final bool hasReadableBytes =
        picked.bytes != null && picked.bytes!.isNotEmpty;
    final bool hasReadablePath = picked.filePath != null &&
        picked.filePath!.trim().isNotEmpty &&
        File(picked.filePath!).existsSync();

    if (!hasReadableBytes && !hasReadablePath) {
      return 'Selected file is empty or unreadable. Please choose a valid PDF, JPG, or PNG file.';
    }

    return validateAndUploadDocument(
      docKey: docKey,
      fileNameOrPath: picked.fileName,
      filePath: picked.filePath,
      bytes: picked.bytes,
      fileSizeBytes: picked.bytes?.length ?? picked.fileSizeBytes,
    );
  }

  /// Validates document format (PDF/JPG/PNG) and strictly below 5 MB size
  /// before recording the selected document.
  /// Does not remove existing button-click red borders (updated on next Submit click)
  /// and does not overwrite an existing valid document when validation fails.
  String? validateAndUploadDocument({
    required String docKey,
    required String fileNameOrPath,
    String? filePath,
    Uint8List? bytes,
    int? fileSizeBytes,
  }) {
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
    notifyListeners();
    return null;
  }

  /// Maps a backend error JSON response onto Step 1/2/3 invalid fields and error message.
  BackendValidationResult applyBackendValidationErrors(
    Map<String, dynamic> responseJson, {
    required String vehicleName,
    required String regNumber,
    bool isPermitRequired = false,
    bool isPucRequired = false,
  }) {
    final result = FormValidationHelper.mapBackendValidationErrors(
      responseJson: responseJson,
      backendToUiFieldMap: backendFieldToUiKeyMap,
      fallbackLocalInvalidFields: () => {
        ...computeStep1FieldErrors(
          vehicleName: vehicleName,
          regNumber: regNumber,
          requireSelectedVehicleType: true,
        ).keys,
        ...computeStep2InvalidFields(),
        ...computeStep3InvalidFields(
          isPermitRequired: isPermitRequired,
          isPucRequired: isPucRequired,
        ),
      },
    );

    final step1Keys = {
      'vehicle_type',
      'vehicle_name',
      'reg_number',
      'seating_capacity',
      'mfg_year',
      'luggage_space',
      'fuel_type',
      'custom_fuel_type',
      'seating_configuration',
      'custom_seating_configuration',
      'seating_layout',
      'ac_facility_type',
      'custom_ac_facility_type',
    };
    final step2Keys = {'photos', 'service_area', 'trip_types'};
    final step3Keys = {
      'doc_rc',
      'doc_insurance',
      'doc_fitness',
      'doc_permit',
      'doc_puc',
    };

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

  /// Prepares the validated payload for `save_details` without inventing a
  /// `vehicle_type_id` when the backend mapping or custom-type contract is unavailable.
  Map<String, dynamic>? buildSaveDetailsPayload({
    required String vehicleName,
    required String regNumber,
    Map<String, dynamic>? vehicleTypeIds,
    int? maxYear,
  }) {
    final validationError = validateStep1Fields(
      vehicleName: vehicleName,
      regNumber: regNumber,
      requireSelectedVehicleType: true,
      maxYear: maxYear,
    );
    if (validationError != null) return null;

    final seats = seatingCapacityInt;
    final year = parseMfgYearInt(_mfgYear.trim(), maxYear: maxYear);
    final luggage = normalizeLuggageSpace(_luggageSpace.trim());
    if (seats == null || year == null || luggage == null) return null;

    final trimmedType = _vehicleType.trim();
    final dynamic resolvedTypeId =
        vehicleTypeIds != null ? vehicleTypeIds[trimmedType] : null;

    return {
      'vehicle_type_id': resolvedTypeId,
      'vehicle_name': vehicleName.trim(),
      'reg_number': FormValidationHelper.formatIndianVehicleRegNumber(regNumber),
      'seating_capacity': seats,
      'mfg_year': year,
      'luggage_space': luggage,
      'description': ?normalizedVehicleDescription,
    };
  }

  /// Prepares the final vehicle review payload ONLY when confirmation checkbox is checked
  /// (`is_confirmed: 1`) and all mandatory fields across Steps 1–3 are valid.
  Map<String, dynamic>? buildSubmitReviewPayload({
    required String vehicleName,
    required String regNumber,
    Map<String, dynamic>? vehicleTypeIds,
    bool isPermitRequired = false,
    bool isPucRequired = false,
    int? maxYear,
  }) {
    if (!_confirmedAccuracy) return null;

    final details = buildSaveDetailsPayload(
      vehicleName: vehicleName,
      regNumber: regNumber,
      vehicleTypeIds: vehicleTypeIds,
      maxYear: maxYear,
    );
    if (details == null) return null;
    if (computeStep2InvalidFields().isNotEmpty) return null;
    if (computeStep3InvalidFields(
      isPermitRequired: isPermitRequired,
      isPucRequired: isPucRequired,
    ).isNotEmpty) {
      return null;
    }

    return {
      ...details,
      'photos_count': _photos.length,
      'amenities': _selectedAmenities
          .where((a) {
            final lower = a.trim().toLowerCase();
            return lower != 'others' && lower != 'luggage';
          })
          .toList(),
      'service_districts': List<String>.from(_serviceDistricts),
      'trip_types': _selectedTripTypes.toList(),
      'documents': _uploadedDocuments.toList(),
      'is_confirmed': 1,
    };
  }

  List<Map<String, String>> get photos => _photos;
  Set<String> get selectedAmenities => _selectedAmenities;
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

  int get selectedExtraAmenitiesCount =>
      extraAmenityOptions.where(_selectedAmenities.contains).length;
  List<String> get serviceDistricts => _serviceDistricts;
  Set<String> get selectedTripTypes => _selectedTripTypes;
  bool get confirmedAccuracy => _confirmedAccuracy;
  Set<String> get uploadedDocuments => _uploadedDocuments;
  bool get isSubmitting => _isSubmitting;

  void setCurrentStep(int step) {
    final clamped = step.clamp(1, 3);
    if (_currentStep == clamped) return;
    _currentStep = clamped;
    notifyListeners();
  }

  void setVehicleType(String type) {
    final changed = _vehicleType != type || !_hasEditedVehicleType;
    if (!changed) return;
    _vehicleType = type;
    _hasEditedVehicleType = true;
    notifyListeners();
  }

  void setSeatingCapacity(String value) {
    if (_seatingCapacity == value) return;
    _seatingCapacity = value;
    notifyListeners();
  }

  void setMfgYear(String value) {
    if (_mfgYear == value) return;
    _mfgYear = value;
    notifyListeners();
  }

  void setLuggageSpace(String value) {
    if (_luggageSpace == value) return;
    _luggageSpace = value;
    notifyListeners();
  }

  void setVehicleDescription(String value) {
    if (_vehicleDescription == value) return;
    _vehicleDescription = value;
    notifyListeners();
  }

  void setFuelType(String value) {
    final bool shouldClearCustom = value != 'Other' && _customFuelType.isNotEmpty;
    if (_fuelType == value && !shouldClearCustom) return;
    _fuelType = value;
    if (value != 'Other') {
      _customFuelType = '';
    }
    notifyListeners();
  }

  void setCustomFuelType(String value) {
    if (_customFuelType == value) return;
    _customFuelType = value;
    notifyListeners();
  }

  void setSeatingConfiguration(String value) {
    final bool shouldClearCustom =
        value != 'Other' && _customSeatingConfiguration.isNotEmpty;
    if (_seatingConfiguration == value && !shouldClearCustom) return;
    _seatingConfiguration = value;
    if (value != 'Other') {
      _customSeatingConfiguration = '';
    }
    notifyListeners();
  }

  void setCustomSeatingConfiguration(String value) {
    if (_customSeatingConfiguration == value) return;
    _customSeatingConfiguration = value;
    notifyListeners();
  }

  void setSeatingLayout(String value) {
    if (_seatingLayout == value) return;
    _seatingLayout = value;
    notifyListeners();
  }

  void setAcFacilityType(String value) {
    final bool shouldClearCustom =
        value != 'Other' && _customAcFacilityType.isNotEmpty;
    if (_acFacilityType == value && !shouldClearCustom) return;
    _acFacilityType = value;
    if (value != 'Other') {
      _customAcFacilityType = '';
    }
    notifyListeners();
  }

  void setCustomAcFacilityType(String value) {
    if (_customAcFacilityType == value) return;
    _customAcFacilityType = value;
    notifyListeners();
  }

  /// Saves a validated AC Facility Type selection from Step 2 and enables `AC`
  /// in a single state update. Returns a validation error message if invalid.
  String? confirmAcFacilitySelection({
    required String facilityType,
    String customFacilityType = '',
  }) {
    final trimmedType = facilityType.trim();
    if (!acFacilityTypeOptions.contains(trimmedType)) {
      return 'Please select an AC facility type.';
    }
    final trimmedCustom = customFacilityType.trim();
    if (trimmedType == 'Other' && trimmedCustom.isEmpty) {
      return 'Enter your AC facility type';
    }

    _acFacilityType = trimmedType;
    _customAcFacilityType = trimmedType == 'Other' ? trimmedCustom : '';
    _selectedAmenities.add('AC');
    _step1InvalidFields.remove('ac_facility_type');
    _step1InvalidFields.remove('custom_ac_facility_type');
    _step1FieldErrors.remove('ac_facility_type');
    _step1FieldErrors.remove('custom_ac_facility_type');
    _step2InvalidFields.remove('ac_facility_type');
    _step2FieldErrors.remove('ac_facility_type');
    if (_step2InvalidFields.isEmpty) {
      _step2ValidationError = null;
    }
    notifyListeners();
    return null;
  }

  /// Deselects the `AC` amenity while preserving the previously chosen AC
  /// facility type in Provider state for review/restore upon re-selection.
  void deselectAcAmenity() {
    final removed = _selectedAmenities.remove('AC');
    final removedAcErr = _step1InvalidFields.remove('ac_facility_type');
    final removedCustomErr =
        _step1InvalidFields.remove('custom_ac_facility_type');
    final hadStep2Err = _step2InvalidFields.remove('ac_facility_type');
    _step1FieldErrors.remove('ac_facility_type');
    _step1FieldErrors.remove('custom_ac_facility_type');
    _step2FieldErrors.remove('ac_facility_type');
    if (_step2InvalidFields.isEmpty) {
      _step2ValidationError = null;
    }
    if (removed || removedAcErr || removedCustomErr || hadStep2Err) {
      notifyListeners();
    }
  }

  void _sortPhotosBySlotOrder() {
    final ext = exteriorPhoto;
    final interior = interiorPhoto;
    final extras = additionalPhotos;
    _photos
      ..clear()
      ..addAll([
        ?ext,
        ?interior,
        ...extras,
      ]);
  }

  String _nextAdditionalLabel() {
    const candidates = ['Side View', 'Dashboard', 'Back View'];
    final usedLabels = additionalPhotos
        .map((p) => (p['label'] ?? '').trim().toLowerCase())
        .where((l) => l.isNotEmpty)
        .toSet();
    for (final candidate in candidates) {
      if (!usedLabels.contains(candidate.toLowerCase())) {
        return candidate;
      }
    }
    int nextIndex = additionalPhotos.length + 3;
    while (usedLabels.contains('photo $nextIndex')) {
      nextIndex++;
    }
    return 'Photo $nextIndex';
  }

  void setExteriorPhoto(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return;
    _photos.removeWhere((p) => _slotForPhoto(p) == exteriorPhotoSlot);
    _photos.add({
      'slot': exteriorPhotoSlot,
      'label': 'Exterior',
      'path': trimmed,
    });
    _sortPhotosBySlotOrder();
    notifyListeners();
  }

  void clearExteriorPhoto() {
    final before = _photos.length;
    _photos.removeWhere((p) => _slotForPhoto(p) == exteriorPhotoSlot);
    if (_photos.length != before) {
      _sortPhotosBySlotOrder();
      notifyListeners();
    }
  }

  void setInteriorPhoto(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return;
    _photos.removeWhere((p) => _slotForPhoto(p) == interiorPhotoSlot);
    _photos.add({
      'slot': interiorPhotoSlot,
      'label': 'Interior',
      'path': trimmed,
    });
    _sortPhotosBySlotOrder();
    notifyListeners();
  }

  void clearInteriorPhoto() {
    final before = _photos.length;
    _photos.removeWhere((p) => _slotForPhoto(p) == interiorPhotoSlot);
    if (_photos.length != before) {
      _sortPhotosBySlotOrder();
      notifyListeners();
    }
  }

  bool addAdditionalPhoto(String path, {String? label}) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || _photos.length >= maxVehiclePhotos) {
      return false;
    }
    _photos.add({
      'slot': additionalPhotoSlot,
      'label': (label != null && label.trim().isNotEmpty)
          ? label.trim()
          : _nextAdditionalLabel(),
      'path': trimmed,
    });
    _sortPhotosBySlotOrder();
    notifyListeners();
    return true;
  }

  bool replaceAdditionalPhotoAt(int additionalIndex, String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    final extras = additionalPhotos;
    if (additionalIndex < 0 || additionalIndex >= extras.length) return false;
    final target = extras[additionalIndex];
    final rawIndex = _photos.indexWhere((p) => identical(p, target));
    if (rawIndex < 0) return false;
    final existingLabel = (target['label'] ?? '').trim();
    _photos[rawIndex] = {
      'slot': additionalPhotoSlot,
      'label': existingLabel.isEmpty ? _nextAdditionalLabel() : existingLabel,
      'path': trimmed,
    };
    _sortPhotosBySlotOrder();
    notifyListeners();
    return true;
  }

  void removeAdditionalPhotoAt(int additionalIndex) {
    final extras = additionalPhotos;
    if (additionalIndex < 0 || additionalIndex >= extras.length) return;
    final target = extras[additionalIndex];
    _photos.removeWhere((p) => identical(p, target));
    _sortPhotosBySlotOrder();
    notifyListeners();
  }

  /// Validates and applies a picked vehicle photo to an explicit slot or
  /// replaces an existing additional photo when [additionalIndex] is provided.
  /// Returns `null` on success or a user-facing validation error message.
  String? validateAndSetVehiclePhoto({
    required String slot,
    required String fileNameOrPath,
    required int? fileSizeBytes,
    String? additionalLabel,
    int? additionalIndex,
  }) {
    final error = FormValidationHelper.validateVehiclePhotoFile(
      fileNameOrPath: fileNameOrPath,
      fileSizeBytes: fileSizeBytes,
    );
    if (error != null) {
      return error;
    }

    if (slot == exteriorPhotoSlot) {
      setExteriorPhoto(fileNameOrPath);
      return null;
    }
    if (slot == interiorPhotoSlot) {
      setInteriorPhoto(fileNameOrPath);
      return null;
    }
    if (additionalIndex != null) {
      final replaced = replaceAdditionalPhotoAt(
        additionalIndex,
        fileNameOrPath,
      );
      if (!replaced) {
        return 'Unable to replace vehicle photo.';
      }
      return null;
    }
    if (_photos.length >= maxVehiclePhotos) {
      return 'Maximum of $maxVehiclePhotos vehicle photos allowed.';
    }
    final added = addAdditionalPhoto(fileNameOrPath, label: additionalLabel);
    if (!added) {
      return 'Unable to add vehicle photo.';
    }
    return null;
  }

  void addPhoto(Map<String, String> photo) {
    final path = (photo['path'] ?? '').trim();
    if (path.isEmpty) return;
    final slot = _slotForPhoto(photo);
    if (slot == exteriorPhotoSlot) {
      setExteriorPhoto(path);
      return;
    }
    if (slot == interiorPhotoSlot) {
      setInteriorPhoto(path);
      return;
    }
    addAdditionalPhoto(path, label: photo['label']);
  }

  void removePhotoAt(int index) {
    if (index < 0 || index >= _photos.length) return;
    _photos.removeAt(index);
    _sortPhotosBySlotOrder();
    notifyListeners();
  }

  static String? _resolveCanonicalAmenity(String raw) {
    final trimmed = raw.trim();
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty || lower == 'others' || lower == 'luggage') {
      return null;
    }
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
    if (canonical == 'AC' && _selectedAmenities.contains(canonical)) {
      deselectAcAmenity();
      return;
    }
    if (_selectedAmenities.contains(canonical)) {
      _selectedAmenities.remove(canonical);
    } else {
      _selectedAmenities.add(canonical);
    }
    notifyListeners();
  }

  /// Replaces selected amenities from the Step 1 multi-select bottom sheet
  /// while rejecting invalid markers (`Others`, `Luggage`) and cleaning up
  /// AC validation state when `AC` is deselected.
  void setSelectedAmenities(Iterable<String> amenities) {
    final filtered = amenities
        .map(_resolveCanonicalAmenity)
        .whereType<String>()
        .toSet();
    final bool hadAc = hasAcAmenitySelected;
    final bool hasAc = filtered.contains('AC');

    if (setEquals(_selectedAmenities, filtered)) {
      if (!hasAc && hadAc) {
        deselectAcAmenity();
      }
      return;
    }

    _selectedAmenities
      ..clear()
      ..addAll(filtered);

    if (!hasAc) {
      _step1InvalidFields.remove('ac_facility_type');
      _step1InvalidFields.remove('custom_ac_facility_type');
      _step1FieldErrors.remove('ac_facility_type');
      _step1FieldErrors.remove('custom_ac_facility_type');
      _step2InvalidFields.remove('ac_facility_type');
      _step2FieldErrors.remove('ac_facility_type');
      if (_step2InvalidFields.isEmpty) {
        _step2ValidationError = null;
      }
    }
    notifyListeners();
  }

  void clearSelectedAmenities() {
    setSelectedAmenities(const <String>[]);
  }

  static String normalizeServiceAreaLabel(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  bool addServiceDistrict(String city) {
    final normalizedDisplay = normalizeServiceAreaLabel(city);
    if (normalizedDisplay.isEmpty) return false;
    final normalizedKey = normalizedDisplay.toLowerCase();
    final exists = _serviceDistricts.any(
      (d) => normalizeServiceAreaLabel(d).toLowerCase() == normalizedKey,
    );
    if (exists) return false;
    _serviceDistricts.add(normalizedDisplay);
    notifyListeners();
    return true;
  }

  void removeServiceDistrict(String city) {
    final targetKey = normalizeServiceAreaLabel(city).toLowerCase();
    final before = _serviceDistricts.length;
    _serviceDistricts.removeWhere(
      (d) => d == city || normalizeServiceAreaLabel(d).toLowerCase() == targetKey,
    );
    if (_serviceDistricts.length != before) {
      notifyListeners();
    }
  }

  void toggleTripType(String tripType) {
    if (_selectedTripTypes.contains(tripType)) {
      _selectedTripTypes.remove(tripType);
    } else {
      _selectedTripTypes.add(tripType);
    }
    notifyListeners();
  }

  void toggleConfirmedAccuracy() {
    _confirmedAccuracy = !_confirmedAccuracy;
    notifyListeners();
  }

  void removeUploadedDocument(String docKey) {
    final removedSet = _uploadedDocuments.remove(docKey);
    final removedName = _uploadedDocumentNames.remove(docKey) != null;
    final removedDoc = _selectedDocuments.remove(docKey) != null;
    if (removedSet || removedName || removedDoc) {
      notifyListeners();
    }
  }

  // Service-delegated streams & actions for ListingWorkspaceScreen
  Stream<List<EnquiryModel>> getOwnerIncomingEnquiriesStream() {
    return FirestoreService.getOwnerIncomingEnquiriesStream();
  }

  Stream<List<VehicleModel>> getOwnerVehiclesStream() {
    return FirestoreService.getOwnerVehiclesStream();
  }

  Future<void> toggleVehicleStatus(String vehicleId, String currentStatus) {
    return FirestoreService.toggleVehicleStatus(vehicleId, currentStatus);
  }

  /// Records a newly submitted listing inside the Owner fleet as
  /// `'under_review'` / `'Verification Pending'` without marking it verified or
  /// exposing it to Customer discovery.
  VehicleModel recordSubmittedPendingListing({
    required String vehicleName,
    String? regNumber,
  }) {
    final trimmedName = vehicleName.trim();
    final trimmedReg = (regNumber ?? '').trim().toUpperCase();
    final displayName = trimmedName.isNotEmpty
        ? trimmedName
        : (trimmedReg.isNotEmpty ? trimmedReg : _vehicleType.trim());
    final String primaryPhoto = _photos
        .map((p) => (p['path'] ?? '').trim())
        .firstWhere((p) => p.isNotEmpty, orElse: () => '');
    return FirestoreService.addSubmittedOwnerListing(
      name: displayName,
      category: _vehicleType.trim(),
      capacity: seatingCapacityInt ?? 0,
      serviceDistricts: List<String>.unmodifiable(_serviceDistricts),
      tripTypes: _selectedTripTypes.toList(growable: false),
      amenities: selectedAmenities.toList(growable: false),
      imageUrl: primaryPhoto.isNotEmpty ? primaryPhoto : null,
    );
  }

  Future<void> respondToEnquiry({
    required String enquiryId,
  }) {
    return FirestoreService.updateEnquiryStatus(
      enquiryId,
      'responded',
    );
  }

  Future<void> submitWorkspaceListing({
    required String name,
    required String category,
    required int capacity,
    required String indicativeRate,
    required List<String> serviceDistricts,
    required List<String> tripTypes,
    required List<String> amenities,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      await FirestoreService.createVehicleListing(
        name: name,
        category: category,
        capacity: capacity,
        indicativeRate: indicativeRate,
        serviceDistricts: serviceDistricts,
        tripTypes: tripTypes,
        amenities: amenities,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> updateWorkspaceListing({
    required String vehicleId,
    required String name,
    required String category,
    required int capacity,
    required String indicativeRate,
    required List<String> serviceDistricts,
    required List<String> tripTypes,
    required List<String> amenities,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      await FirestoreService.updateVehicleListing(
        vehicleId: vehicleId,
        name: name,
        category: category,
        capacity: capacity,
        indicativeRate: indicativeRate,
        serviceDistricts: serviceDistricts,
        tripTypes: tripTypes,
        amenities: amenities,
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

