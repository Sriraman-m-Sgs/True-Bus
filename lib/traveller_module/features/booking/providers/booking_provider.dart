import 'dart:async';
import 'package:flutter/material.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Manages shared multi-step Traveller booking, contact, fare, payment, and invoice state.
class BookingProvider extends ChangeNotifier {
  static const int defaultPaymentSeconds = 14 * 60 + 58;

  // Selected Vehicle
  String? _vehicleId;
  CustomerVehicleModel? _vehicle;
  String? _vehicleTitle;
  String? _vehicleImage;
  String? _vehicleSpecs;

  // Step 1: Trip Configuration
  String _tripType = 'Round trip';
  String _pickupLocation = '';
  String _destinationLocation = '';
  String _passengerCount = '';
  String _specialRequirements = '';
  DateTime? _departureDate;
  DateTime? _returnDate;
  TimeOfDay? _pickupTime;
  TimeOfDay? _endTime;
  String? _selectedTripPurpose;
  Set<String> _tripInvalidFields = <String>{};
  String? _tripErrorMessage;

  // Step 2: Contact Details
  String _contactName = '';
  String _contactPhone = '';
  String _contactEmail = '';
  String? _contactErrorMessage;
  Set<String> _contactInvalidFields = <String>{};

  // Step 3 & 4: Fare & Payment
  bool _agreeToTerms = true;
  bool _termsValidationError = false;
  String _amount = '₹28,758';
  String? _selectedPaymentMethod;
  int _remainingSeconds = defaultPaymentSeconds;
  Timer? _paymentTimer;

  // Step 5: Booking Details / Invoice
  bool _isDownloadingInvoice = false;

  String? get vehicleId => _vehicleId;
  CustomerVehicleModel? get vehicle => _vehicle;
  String? get vehicleTitle => _vehicleTitle;
  String? get vehicleImage => _vehicleImage;
  String? get vehicleSpecs => _vehicleSpecs;

  String get tripType => _tripType;
  String get pickupLocation => _pickupLocation;
  String get destinationLocation => _destinationLocation;
  String get passengerCount => _passengerCount;
  String get specialRequirements => _specialRequirements;
  DateTime? get departureDate => _departureDate;
  DateTime? get returnDate => _returnDate;
  TimeOfDay? get pickupTime => _pickupTime;
  TimeOfDay? get endTime => _endTime;
  String? get selectedTripPurpose => _selectedTripPurpose;
  Set<String> get tripInvalidFields => Set.unmodifiable(_tripInvalidFields);
  String? get tripErrorMessage => _tripErrorMessage;

  String get contactName => _contactName;
  String get contactPhone => _contactPhone;
  String get contactEmail => _contactEmail;
  String? get contactErrorMessage => _contactErrorMessage;
  Set<String> get contactInvalidFields => Set.unmodifiable(_contactInvalidFields);

  bool get agreeToTerms => _agreeToTerms;
  bool get termsValidationError => _termsValidationError;
  String get amount => _amount;
  String? get selectedPaymentMethod => _selectedPaymentMethod;
  int get remainingSeconds => _remainingSeconds;
  bool get isDownloadingInvoice => _isDownloadingInvoice;

  String get paymentTimerString {
    final int minutes = _remainingSeconds ~/ 60;
    final int seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void setVehicleDetails({
    String? vehicleId,
    CustomerVehicleModel? vehicle,
    String? title,
    String? image,
    String? specs,
  }) {
    _vehicleId = vehicleId ?? vehicle?.vehicleId;
    _vehicle = vehicle;
    _vehicleTitle = title;
    _vehicleImage = image;
    _vehicleSpecs = specs;
    notifyListeners();
  }

  void setTripType(String value) {
    if (_tripType == value) return;
    _tripType = value;
    notifyListeners();
  }

  void setDepartureDate(DateTime date) {
    _departureDate = date;
    if (_returnDate != null && _returnDate!.isBefore(date)) {
      _returnDate = date.add(const Duration(days: 1));
    }
    notifyListeners();
  }

  void setReturnDate(DateTime date) {
    _returnDate = date;
    notifyListeners();
  }

  void setPickupTime(TimeOfDay time) {
    _pickupTime = time;
    notifyListeners();
  }

  void setEndTime(TimeOfDay time) {
    _endTime = time;
    notifyListeners();
  }

  void setTripPurpose(String? purpose) {
    if (_selectedTripPurpose == purpose) return;
    _selectedTripPurpose = purpose;
    notifyListeners();
  }

  void saveTripDetails({
    String? vehicleTitle,
    String? vehicleImage,
    String? vehicleSpecs,
    required String pickupLocation,
    required String destinationLocation,
    required String passengerCount,
    required String specialRequirements,
  }) {
    if (vehicleTitle != null) _vehicleTitle = vehicleTitle;
    if (vehicleImage != null) _vehicleImage = vehicleImage;
    if (vehicleSpecs != null) _vehicleSpecs = vehicleSpecs;
    _pickupLocation = pickupLocation.trim();
    _destinationLocation = destinationLocation.trim();
    _passengerCount = passengerCount.trim();
    _specialRequirements = specialRequirements.trim();
    notifyListeners();
  }

  /// Validates Step 1 (BookingScreen) mandatory fields on button click only.
  /// Optional fields (`tripPurpose`, `specialRequirements`) never block or highlight.
  bool validateAndSaveTripDetails({
    String? vehicleId,
    CustomerVehicleModel? vehicle,
    String? vehicleTitle,
    String? vehicleImage,
    String? vehicleSpecs,
    required String pickupLocation,
    required String destinationLocation,
    required String passengerCount,
    required String specialRequirements,
  }) {
    if (vehicleId != null) _vehicleId = vehicleId;
    if (vehicle != null) {
      _vehicle = vehicle;
      _vehicleId ??= vehicle.vehicleId;
    }
    if (vehicleTitle != null) _vehicleTitle = vehicleTitle;
    if (vehicleImage != null) _vehicleImage = vehicleImage;
    if (vehicleSpecs != null) _vehicleSpecs = vehicleSpecs;
    _pickupLocation = pickupLocation.trim();
    _destinationLocation = destinationLocation.trim();
    _passengerCount = passengerCount.trim();
    _specialRequirements = specialRequirements.trim();

    final Set<String> nextInvalid = <String>{};
    if (_pickupLocation.isEmpty) {
      nextInvalid.add('pickup');
    }
    if (_destinationLocation.isEmpty) {
      nextInvalid.add('destination');
    }
    if (_departureDate == null) {
      nextInvalid.add('departure_date');
    }
    if (_pickupTime == null) {
      nextInvalid.add('pickup_time');
    }
    bool invalidLocalTimeRange = false;
    if (_tripType == 'Round trip') {
      if (_returnDate == null ||
          (_departureDate != null && _returnDate!.isBefore(_departureDate!))) {
        nextInvalid.add('return_date');
      }
    } else if (_tripType == 'Local trip') {
      if (_endTime == null) {
        nextInvalid.add('end_time');
      } else if (_pickupTime != null) {
        final int startMinutes = _pickupTime!.hour * 60 + _pickupTime!.minute;
        final int endMinutes = _endTime!.hour * 60 + _endTime!.minute;
        if (endMinutes <= startMinutes) {
          nextInvalid.add('end_time');
          invalidLocalTimeRange = true;
        }
      }
    }
    if (!FormValidationHelper.isPositiveInt(_passengerCount)) {
      nextInvalid.add('passengers');
    }

    _tripInvalidFields = nextInvalid;
    if (nextInvalid.isNotEmpty) {
      if (invalidLocalTimeRange &&
          nextInvalid.length == 1 &&
          nextInvalid.contains('end_time')) {
        _tripErrorMessage = 'End time must be later than start time.';
      } else if (nextInvalid.contains('passengers') &&
          _passengerCount.isNotEmpty &&
          !FormValidationHelper.isPositiveInt(_passengerCount)) {
        _tripErrorMessage = 'Please enter a valid positive passenger count.';
      } else {
        _tripErrorMessage = 'Please fill in all required trip details (*).';
      }
      notifyListeners();
      return false;
    }

    _tripErrorMessage = null;
    notifyListeners();
    return true;
  }

  void clearTripValidation() {
    if (_tripInvalidFields.isEmpty && _tripErrorMessage == null) return;
    _tripInvalidFields = <String>{};
    _tripErrorMessage = null;
    notifyListeners();
  }

  bool validateAndSaveContact({
    required String name,
    required String phone,
    String email = '',
  }) {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    final trimmedEmail = email.trim();

    final Set<String> nextInvalid = <String>{};
    String? nextError;

    if (trimmedName.isEmpty) {
      nextInvalid.add('contact_name');
      nextError ??= 'Please enter your full name';
    }
    if (!FormValidationHelper.isValidIndianMobile(trimmedPhone)) {
      nextInvalid.add('contact_phone');
      nextError ??= 'Please enter a valid 10-digit mobile number';
    }
    if (!FormValidationHelper.isValidEmailIfPresent(trimmedEmail)) {
      nextInvalid.add('contact_email');
      nextError ??= 'Please enter a valid email address';
    }

    _contactInvalidFields = nextInvalid;
    if (nextInvalid.isNotEmpty) {
      _contactErrorMessage = nextError;
      notifyListeners();
      return false;
    }

    _contactErrorMessage = null;
    _contactName = trimmedName;
    _contactPhone = trimmedPhone;
    _contactEmail = trimmedEmail;
    notifyListeners();
    return true;
  }

  void clearContactError() {
    if (_contactErrorMessage == null && _contactInvalidFields.isEmpty) return;
    _contactErrorMessage = null;
    _contactInvalidFields = <String>{};
    notifyListeners();
  }

  void setAgreeToTerms(bool value) {
    if (_agreeToTerms == value) return;
    _agreeToTerms = value;
    notifyListeners();
  }

  bool validateTermsOnConfirm() {
    final nextError = !_agreeToTerms;
    if (_termsValidationError != nextError) {
      _termsValidationError = nextError;
      notifyListeners();
    }
    return _agreeToTerms;
  }

  void clearTermsValidation() {
    if (!_termsValidationError) return;
    _termsValidationError = false;
    notifyListeners();
  }

  void setAmount(String amount) {
    if (_amount == amount) return;
    _amount = amount;
    notifyListeners();
  }

  void startPaymentSession({String? amount}) {
    if (amount != null && amount.isNotEmpty) {
      _amount = amount;
    }
    _paymentTimer?.cancel();
    _remainingSeconds = defaultPaymentSeconds;
    notifyListeners();
    _paymentTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
  }

  void stopPaymentTimer() {
    _paymentTimer?.cancel();
    _paymentTimer = null;
  }

  void selectPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }

  void setDownloadingInvoice(bool value) {
    if (_isDownloadingInvoice == value) return;
    _isDownloadingInvoice = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _paymentTimer?.cancel();
    super.dispose();
  }
}

