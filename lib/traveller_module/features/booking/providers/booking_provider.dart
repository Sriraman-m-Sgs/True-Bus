import 'dart:async';
import 'package:flutter/material.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/bookings/services/booking_api_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Result returned by [BookingProvider.submitBooking] (`type: 2519`).
class BookingSubmissionOutcome {
  final bool success;
  final bool unauthorized;
  final String message;
  final BookingCreateResponseModel? response;

  const BookingSubmissionOutcome({
    required this.success,
    this.unauthorized = false,
    required this.message,
    this.response,
  });
}

/// Result returned by Customer booking mutation APIs (`type: 2524` & `2525`).
class CustomerBookingActionOutcome {
  final bool success;
  final bool unauthorized;
  final String message;
  final CustomerCancelBookingResponseModel? cancelResponse;
  final CustomerAdvancePaymentResponseModel? paymentResponse;

  const CustomerBookingActionOutcome({
    required this.success,
    this.unauthorized = false,
    required this.message,
    this.cancelResponse,
    this.paymentResponse,
  });
}

/// Manages shared multi-step Traveller booking, contact, fare, payment, and invoice state.
class BookingProvider extends ChangeNotifier {
  static const int defaultPaymentSeconds = 14 * 60 + 58;

  static DateTime Function() _clock = DateTime.now;

  @visibleForTesting
  static void setTestClock(DateTime Function()? clockOverride) {
    _clock = clockOverride ?? DateTime.now;
  }

  static DateTime get now => _clock();

  static DateTime get todayDateOnly {
    final current = _clock();
    return DateTime(current.year, current.month, current.day);
  }

  static bool isPastDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.isBefore(todayDateOnly);
  }

  static bool isToday(DateTime date) {
    final today = todayDateOnly;
    return date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
  }

  static bool isPastTimeForDate(DateTime date, TimeOfDay time) {
    final d = DateTime(date.year, date.month, date.day);
    final today = todayDateOnly;
    if (d.isBefore(today)) return true;
    if (d.isAfter(today)) return false;
    final current = _clock();
    final nowMinutes = current.hour * 60 + current.minute;
    final selectedMinutes = time.hour * 60 + time.minute;
    return selectedMinutes < nowMinutes;
  }

  static DateTime clampSelectableDate(DateTime candidate, DateTime minDate) {
    final c = DateTime(candidate.year, candidate.month, candidate.day);
    final m = DateTime(minDate.year, minDate.month, minDate.day);
    return c.isBefore(m) ? m : c;
  }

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
  String _approxKm = '';
  String _specialRequirements = '';
  DateTime? _departureDate;
  DateTime? _returnDate;
  TimeOfDay? _pickupTime;
  TimeOfDay? _endTime;
  String? _selectedTripPurpose;
  Set<String> _tripInvalidFields = <String>{};
  String? _tripErrorMessage;

  // Step 2: Contact Details & Optional Customer Metadata (API 2519)
  String _contactName = '';
  String _contactPhone = '';
  String _contactEmail = '';
  String? _bookingFor;
  bool _whatsappUpdates = false;
  String _address = '';
  String _city = '';
  String _pincode = '';
  String _altName = '';
  String _altMobile = '';
  String? _altRelation;
  String _company = '';
  String _gstin = '';
  String? _contactErrorMessage;
  Set<String> _contactInvalidFields = <String>{};

  // API 2508 Booking Dropdown Load State
  bool _isDropdownLoading = false;
  String? _dropdownError;

  // API 2519 Submission & API 2520 Detail state
  bool _isSubmittingBooking = false;
  String? _bookingSubmissionError;
  BookingCreateResponseModel? _lastCreatedBooking;
  bool _isDetailLoading = false;
  String? _bookingDetailError;
  BookingDetailModel? _loadedBookingDetail;
  bool _isCancellingBooking = false;
  String? _cancelBookingError;
  bool _isPayingAdvance = false;
  String? _advancePaymentError;
  int _sessionEpoch = 0;

  // Step 3 & 4: Fare & Payment
  bool _agreeToTerms = true;
  bool _termsValidationError = false;
  String _amount = '';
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
  String get approxKm => _approxKm;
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
  String? get bookingFor => _bookingFor;
  bool get whatsappUpdates => _whatsappUpdates;
  String get address => _address;
  String get city => _city;
  String get pincode => _pincode;
  String get altName => _altName;
  String get altMobile => _altMobile;
  String? get altRelation => _altRelation;
  String get company => _company;
  String get gstin => _gstin;
  String? get contactErrorMessage => _contactErrorMessage;
  Set<String> get contactInvalidFields => Set.unmodifiable(_contactInvalidFields);

  bool get isDropdownLoading => _isDropdownLoading;
  String? get dropdownError => _dropdownError;
  bool get hasLoadedBookingDropdowns =>
      OwnerListingDropdownConfig.hasBookingDropdownOptions;

  static bool isOneWayTripLabel(String raw) =>
      raw.trim().toLowerCase().contains('one way');

  static bool isLocalTripLabel(String raw) =>
      raw.trim().toLowerCase().contains('local');

  static bool requiresReturnDateForTripType(String raw) =>
      !isOneWayTripLabel(raw) && !isLocalTripLabel(raw);

  static bool isTripTypeSelected(String current, String candidate) {
    final c = current.trim().toLowerCase();
    final t = candidate.trim().toLowerCase();
    if (c == t) return true;
    if (isOneWayTripLabel(c) && isOneWayTripLabel(t)) return true;
    if (isLocalTripLabel(c) && isLocalTripLabel(t)) return true;
    if (c.contains('round') && t.contains('round')) return true;
    if (c == 'outstation' && t == 'outstation') return true;
    return false;
  }

  /// Ensures API `2508` lists (including `905`–`910`) are loaded for booking forms.
  Future<bool> ensureDropdownOptionsLoaded({
    String? cid,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        OwnerListingDropdownConfig.hasBookingDropdownOptions &&
        OwnerListingDropdownConfig.hasPaymentMethodOptions) {
      if (_dropdownError != null) {
        _dropdownError = null;
        notifyListeners();
      }
      return true;
    }

    _isDropdownLoading = true;
    _dropdownError = null;
    notifyListeners();

    final ok = await BookingApiService.ensureBookingDropdownOptionsLoaded(
      cid: cid,
      forceRefresh: forceRefresh,
    );
    _isDropdownLoading = false;
    _dropdownError = ok ? null : BookingApiService.lastDropdownError;
    if (ok && OwnerListingDropdownConfig.tripTypeEntries.isNotEmpty) {
      final matched = OwnerListingDropdownConfig.tripTypeEntries.firstWhere(
        (entry) => isTripTypeSelected(_tripType, entry.label),
        orElse: () => OwnerListingDropdownConfig.tripTypeEntries.first,
      );
      _tripType = matched.label;
    }
    notifyListeners();
    return ok;
  }

  bool get isSubmittingBooking => _isSubmittingBooking;
  String? get bookingSubmissionError => _bookingSubmissionError;
  BookingCreateResponseModel? get lastCreatedBooking => _lastCreatedBooking;
  bool get isDetailLoading => _isDetailLoading;
  String? get bookingDetailError => _bookingDetailError;
  BookingDetailModel? get loadedBookingDetail => _loadedBookingDetail;
  bool get isCancellingBooking => _isCancellingBooking;
  String? get cancelBookingError => _cancelBookingError;
  bool get isPayingAdvance => _isPayingAdvance;
  String? get advancePaymentError => _advancePaymentError;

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

  void setApproxKm(String value) {
    final trimmed = value.trim();
    if (_approxKm == trimmed) return;
    _approxKm = trimmed;
    notifyListeners();
  }

  void setOptionalContactMetadata({
    String? bookingFor,
    bool? whatsappUpdates,
    String? address,
    String? city,
    String? pincode,
    String? altName,
    String? altMobile,
    String? altRelation,
    String? company,
    String? gstin,
  }) {
    if (bookingFor != null) _bookingFor = bookingFor.trim().isEmpty ? null : bookingFor.trim();
    if (whatsappUpdates != null) _whatsappUpdates = whatsappUpdates;
    if (address != null) _address = address.trim();
    if (city != null) _city = city.trim();
    if (pincode != null) _pincode = pincode.trim();
    if (altName != null) _altName = altName.trim();
    if (altMobile != null) _altMobile = altMobile.trim();
    if (altRelation != null) _altRelation = altRelation.trim().isEmpty ? null : altRelation.trim();
    if (company != null) _company = company.trim();
    if (gstin != null) _gstin = gstin.trim();
    notifyListeners();
  }

  void saveTripDetails({
    String? vehicleTitle,
    String? vehicleImage,
    String? vehicleSpecs,
    required String pickupLocation,
    required String destinationLocation,
    required String passengerCount,
    String? approxKm,
    required String specialRequirements,
  }) {
    if (vehicleTitle != null) _vehicleTitle = vehicleTitle;
    if (vehicleImage != null) _vehicleImage = vehicleImage;
    if (vehicleSpecs != null) _vehicleSpecs = vehicleSpecs;
    _pickupLocation = pickupLocation.trim();
    _destinationLocation = destinationLocation.trim();
    _passengerCount = passengerCount.trim();
    if (approxKm != null) _approxKm = approxKm.trim();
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
    String? approxKm,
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
    if (approxKm != null) _approxKm = approxKm.trim();
    _specialRequirements = specialRequirements.trim();

    final Set<String> nextInvalid = <String>{};
    if (_pickupLocation.isEmpty) {
      nextInvalid.add('pickup');
    }
    if (_destinationLocation.isEmpty) {
      nextInvalid.add('destination');
    }
    bool invalidPastDeparture = false;
    bool invalidPastPickupTime = false;
    bool invalidPastEndTime = false;
    bool invalidLocalTimeRange = false;

    if (_departureDate == null) {
      nextInvalid.add('departure_date');
    } else if (isPastDate(_departureDate!)) {
      nextInvalid.add('departure_date');
      invalidPastDeparture = true;
    }

    if (_pickupTime == null) {
      nextInvalid.add('pickup_time');
    } else if (_departureDate != null &&
        !invalidPastDeparture &&
        isPastTimeForDate(_departureDate!, _pickupTime!)) {
      nextInvalid.add('pickup_time');
      invalidPastPickupTime = true;
    }

    if (requiresReturnDateForTripType(_tripType)) {
      if (_returnDate == null ||
          isPastDate(_returnDate!) ||
          (_departureDate != null && _returnDate!.isBefore(_departureDate!))) {
        nextInvalid.add('return_date');
      }
    } else if (isLocalTripLabel(_tripType)) {
      if (_endTime == null) {
        nextInvalid.add('end_time');
      } else {
        if (_departureDate != null &&
            !invalidPastDeparture &&
            isPastTimeForDate(_departureDate!, _endTime!)) {
          nextInvalid.add('end_time');
          invalidPastEndTime = true;
        }
        if (_pickupTime != null) {
          final int startMinutes =
              _pickupTime!.hour * 60 + _pickupTime!.minute;
          final int endMinutes = _endTime!.hour * 60 + _endTime!.minute;
          if (endMinutes <= startMinutes) {
            nextInvalid.add('end_time');
            invalidLocalTimeRange = true;
          }
        }
      }
    }
    if (!FormValidationHelper.isPositiveInt(_passengerCount)) {
      nextInvalid.add('passengers');
    }

    _tripInvalidFields = nextInvalid;
    if (nextInvalid.isNotEmpty) {
      if (invalidPastDeparture && nextInvalid.length == 1) {
        _tripErrorMessage = 'Departure date cannot be in the past.';
      } else if (invalidPastPickupTime && nextInvalid.length == 1) {
        _tripErrorMessage = 'Pickup time cannot be in the past for today.';
      } else if (invalidPastEndTime && nextInvalid.length == 1) {
        _tripErrorMessage = 'End time cannot be in the past for today.';
      } else if (invalidLocalTimeRange &&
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

  static String formatApiDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String formatApiTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  /// Validates required booking fields and submits API `2519` (Booking Insert).
  /// Prevents duplicate submissions while a request is already in flight.
  Future<BookingSubmissionOutcome> submitBooking({
    String? cid,
    String? token,
  }) async {
    if (_isSubmittingBooking) {
      return const BookingSubmissionOutcome(
        success: false,
        message: 'Booking submission is already in progress.',
      );
    }

    _bookingSubmissionError = null;
    final resolvedBusId = (_vehicleId ?? _vehicle?.vehicleId ?? '').trim();
    if (resolvedBusId.isEmpty) {
      const msg = 'Vehicle selection is required to create a booking.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    if (_pickupLocation.trim().isEmpty || _destinationLocation.trim().isEmpty) {
      const msg = 'Pickup and destination locations are required.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    if (_departureDate == null || isPastDate(_departureDate!)) {
      final msg = _departureDate == null
          ? 'Departure date is required.'
          : 'Departure date cannot be in the past.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return BookingSubmissionOutcome(success: false, message: msg);
    }
    if (_pickupTime != null &&
        isPastTimeForDate(_departureDate!, _pickupTime!)) {
      const msg = 'Pickup time cannot be in the past for today.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    if (requiresReturnDateForTripType(_tripType) &&
        (_returnDate == null ||
            isPastDate(_returnDate!) ||
            _returnDate!.isBefore(_departureDate!))) {
      const msg = 'Please select a valid return date.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    final int? parsedPassengers = int.tryParse(_passengerCount.trim());
    if (parsedPassengers == null || parsedPassengers <= 0) {
      const msg = 'Please enter a valid passenger count.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    final double? parsedKm = FormValidationHelper.parsePositiveDecimal(_approxKm);
    if (parsedKm == null) {
      const msg = 'Please enter the estimated distance (approx. km).';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }
    if (_contactName.trim().isEmpty ||
        !FormValidationHelper.isValidIndianMobile(_contactPhone.trim())) {
      const msg = 'Customer name and valid 10-digit mobile number are required.';
      _bookingSubmissionError = msg;
      notifyListeners();
      return const BookingSubmissionOutcome(success: false, message: msg);
    }

    final int requestEpoch = _sessionEpoch;
    _isSubmittingBooking = true;
    notifyListeners();

    try {
      // Ensure API 2508 booking dropdown IDs (905–908) are loaded from server.
      await BookingApiService.ensureBookingDropdownOptionsLoaded(cid: cid);

      final String? tripTypeId =
          OwnerListingDropdownConfig.resolveTripTypeId(_tripType);
      if (tripTypeId == null || tripTypeId.isEmpty) {
        const msg =
            'Unable to resolve trip type ID from server. Please check your connection and try again.';
        _bookingSubmissionError = msg;
        return const BookingSubmissionOutcome(success: false, message: msg);
      }

      final DateTime effectiveReturnDate = _returnDate ?? _departureDate!;
      final String? purposeId = _selectedTripPurpose != null
          ? OwnerListingDropdownConfig.resolveTripPurposeId(
              _selectedTripPurpose!,
            )
          : null;
      final String? bookingForId = _bookingFor != null
          ? OwnerListingDropdownConfig.resolveBookingForId(_bookingFor!)
          : null;
      final String? relationId = _altRelation != null
          ? OwnerListingDropdownConfig.resolveAltRelationId(_altRelation!)
          : null;

      final request = BookingCreateRequest(
        busId: resolvedBusId,
        tripTypeId: tripTypeId,
        pickup: _pickupLocation.trim(),
        destination: _destinationLocation.trim(),
        departDate: formatApiDate(_departureDate!),
        returnDate: formatApiDate(effectiveReturnDate),
        passengers: parsedPassengers,
        approxKm: parsedKm == parsedKm.roundToDouble()
            ? parsedKm.toInt().toString()
            : parsedKm.toStringAsFixed(2),
        customerName: _contactName.trim(),
        customerMobile: _contactPhone.trim(),
        pickupTime: _pickupTime != null ? formatApiTime(_pickupTime!) : null,
        purposeId: purposeId,
        notes: _specialRequirements.trim().isNotEmpty
            ? _specialRequirements.trim()
            : null,
        customerEmail: _contactEmail.trim().isNotEmpty
            ? _contactEmail.trim()
            : null,
        bookingForId: bookingForId,
        whatsappUpdates: _whatsappUpdates ? '1' : null,
        address: _address.trim().isNotEmpty ? _address.trim() : null,
        city: _city.trim().isNotEmpty ? _city.trim() : null,
        pincode: _pincode.trim().isNotEmpty ? _pincode.trim() : null,
        altName: _altName.trim().isNotEmpty ? _altName.trim() : null,
        altMobile: _altMobile.trim().isNotEmpty ? _altMobile.trim() : null,
        relationId: relationId,
        company: _company.trim().isNotEmpty ? _company.trim() : null,
        gstin: _gstin.trim().isNotEmpty ? _gstin.trim() : null,
      );

      final response = await BookingApiService.createBooking(
        request,
        cid: cid,
        token: token,
      );

      if (_sessionEpoch != requestEpoch) {
        return const BookingSubmissionOutcome(
          success: false,
          message: 'Session changed. Please sign in and retry.',
        );
      }

      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to create booking right now.';
        _bookingSubmissionError = msg;
        return BookingSubmissionOutcome(
          success: false,
          message: msg,
          response: response,
        );
      }

      if (response.bookingId == null || response.bookingId!.isEmpty) {
        const msg = 'Server did not return a valid booking ID.';
        _bookingSubmissionError = msg;
        return BookingSubmissionOutcome(
          success: false,
          message: msg,
          response: response,
        );
      }

      _lastCreatedBooking = response;
      _bookingSubmissionError = null;
      return BookingSubmissionOutcome(
        success: true,
        message: response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Booking created successfully',
        response: response,
      );
    } on UnauthorizedApiException catch (e) {
      _bookingSubmissionError = e.message;
      return BookingSubmissionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BookingApiException catch (e) {
      _bookingSubmissionError = e.message;
      return BookingSubmissionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg = 'Something went wrong while creating booking. Please try again.';
      _bookingSubmissionError = msg;
      return const BookingSubmissionOutcome(success: false, message: msg);
    } finally {
      _isSubmittingBooking = false;
      notifyListeners();
    }
  }

  /// Checks if an authenticated Customer or Owner token currently exists.
  static Future<bool> hasAuthenticatedSession() async {
    final token = (await AuthStorageService.getToken())?.trim() ?? '';
    return token.isNotEmpty;
  }

  /// Loads live booking details via API `2520` (accessible to both Customer & Owner).
  Future<BookingDetailModel?> loadBookingDetail({
    required String bookingId,
    String? cid,
    String? token,
  }) async {
    final int requestEpoch = _sessionEpoch;
    _isDetailLoading = true;
    _bookingDetailError = null;
    notifyListeners();

    try {
      final response = await BookingApiService.fetchBookingDetails(
        bookingId: bookingId,
        cid: cid,
        token: token,
      );
      if (_sessionEpoch != requestEpoch) {
        return null;
      }
      if (response.error || response.detail == null) {
        _bookingDetailError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Booking not found';
        return null;
      }
      _loadedBookingDetail = response.detail;
      _bookingDetailError = null;
      return response.detail;
    } on UnauthorizedApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _bookingDetailError = e.message;
      }
      return null;
    } on BookingApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _bookingDetailError = e.message;
      }
      return null;
    } catch (_) {
      if (_sessionEpoch == requestEpoch) {
        _bookingDetailError = 'Unable to load booking details right now.';
      }
      return null;
    } finally {
      if (_sessionEpoch == requestEpoch) {
        _isDetailLoading = false;
        notifyListeners();
      }
    }
  }

  /// Cancels an active Customer booking (`type: 2524`).
  ///
  /// Prevents duplicate submissions and performs zero optimistic mutations.
  /// Optional [reason] is validated and passed to [BookingApiService] for
  /// future backend cancellation-reason parameter readiness.
  Future<CustomerBookingActionOutcome> cancelCustomerBooking({
    required String bookingId,
    String? reason,
    String? cid,
    String? token,
  }) async {
    if (_isCancellingBooking || _isPayingAdvance) {
      return const CustomerBookingActionOutcome(
        success: false,
        message: 'A booking request is already in progress.',
      );
    }
    if (reason != null && reason.trim().isEmpty) {
      return const CustomerBookingActionOutcome(
        success: false,
        message: 'Please provide a cancellation reason.',
      );
    }

    final int requestEpoch = _sessionEpoch;
    _isCancellingBooking = true;
    _cancelBookingError = null;
    notifyListeners();

    try {
      final response = await BookingApiService.cancelCustomerBooking(
        bookingId: bookingId,
        reason: reason,
        cid: cid,
        token: token,
      );
      if (_sessionEpoch != requestEpoch) {
        return const CustomerBookingActionOutcome(
          success: false,
          message: 'Session changed. Please sign in and retry.',
        );
      }
      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to cancel booking right now.';
        _cancelBookingError = msg;
        return CustomerBookingActionOutcome(
          success: false,
          message: msg,
          cancelResponse: response,
        );
      }
      _cancelBookingError = null;
      return CustomerBookingActionOutcome(
        success: true,
        message: response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Booking cancelled',
        cancelResponse: response,
      );
    } on UnauthorizedApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _cancelBookingError = e.message;
      }
      return CustomerBookingActionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BookingApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _cancelBookingError = e.message;
      }
      return CustomerBookingActionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg = 'Unable to cancel booking right now. Please try again.';
      if (_sessionEpoch == requestEpoch) {
        _cancelBookingError = msg;
      }
      return const CustomerBookingActionOutcome(success: false, message: msg);
    } finally {
      if (_sessionEpoch == requestEpoch) {
        _isCancellingBooking = false;
        notifyListeners();
      }
    }
  }

  /// Marks 20% advance paid in test mode (`type: 2525`).
  ///
  /// Uses API `2508` list ID `910` to map [paymentMethod] (`UPI`, `Card`,
  /// `Net Banking`) to numeric ID `1`, `2`, `3`, prevents duplicate requests,
  /// and performs zero optimistic local updates.
  Future<CustomerBookingActionOutcome> payAdvanceBooking({
    required String bookingId,
    required String paymentMethod,
    String? cid,
    String? token,
  }) async {
    if (_isPayingAdvance || _isCancellingBooking) {
      return const CustomerBookingActionOutcome(
        success: false,
        message: 'A payment request is already in progress.',
      );
    }

    final int requestEpoch = _sessionEpoch;
    _isPayingAdvance = true;
    _advancePaymentError = null;
    notifyListeners();

    try {
      if (!OwnerListingDropdownConfig.hasPaymentMethodOptions) {
        await BookingApiService.ensureBookingDropdownOptionsLoaded(cid: cid);
      }

      final resolvedMethodId =
          OwnerListingDropdownConfig.resolvePaymentMethodId(paymentMethod);
      if (resolvedMethodId == null || resolvedMethodId.isEmpty) {
        const msg = 'Unable to resolve selected payment method.';
        _advancePaymentError = msg;
        return const CustomerBookingActionOutcome(
          success: false,
          message: msg,
        );
      }

      final response = await BookingApiService.markAdvancePaid(
        bookingId: bookingId,
        paymentMethod: resolvedMethodId,
        cid: cid,
        token: token,
      );
      if (_sessionEpoch != requestEpoch) {
        return const CustomerBookingActionOutcome(
          success: false,
          message: 'Session changed. Please sign in and retry.',
        );
      }
      if (response.error) {
        final msg = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to complete advance payment right now.';
        _advancePaymentError = msg;
        return CustomerBookingActionOutcome(
          success: false,
          message: msg,
          paymentResponse: response,
        );
      }
      _advancePaymentError = null;
      return CustomerBookingActionOutcome(
        success: true,
        message: response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Advance payment confirmed',
        paymentResponse: response,
      );
    } on UnauthorizedApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _advancePaymentError = e.message;
      }
      return CustomerBookingActionOutcome(
        success: false,
        unauthorized: true,
        message: e.message,
      );
    } on BookingApiException catch (e) {
      if (_sessionEpoch == requestEpoch) {
        _advancePaymentError = e.message;
      }
      return CustomerBookingActionOutcome(
        success: false,
        message: e.message,
      );
    } catch (_) {
      const msg =
          'Unable to complete advance payment right now. Please try again.';
      if (_sessionEpoch == requestEpoch) {
        _advancePaymentError = msg;
      }
      return const CustomerBookingActionOutcome(success: false, message: msg);
    } finally {
      if (_sessionEpoch == requestEpoch) {
        _isPayingAdvance = false;
        notifyListeners();
      }
    }
  }

  /// Clears all account-specific booking draft, submission, and detail state on
  /// logout or session expiry so another account never sees stale booking data.
  void clearSessionState() {
    _sessionEpoch++;
    stopPaymentTimer();
    _vehicleId = null;
    _vehicle = null;
    _vehicleTitle = null;
    _vehicleImage = null;
    _vehicleSpecs = null;
    _tripType = 'Round trip';
    _pickupLocation = '';
    _destinationLocation = '';
    _passengerCount = '';
    _approxKm = '';
    _specialRequirements = '';
    _departureDate = null;
    _returnDate = null;
    _pickupTime = null;
    _endTime = null;
    _selectedTripPurpose = null;
    _tripInvalidFields = <String>{};
    _tripErrorMessage = null;
    _contactName = '';
    _contactPhone = '';
    _contactEmail = '';
    _bookingFor = null;
    _whatsappUpdates = false;
    _address = '';
    _city = '';
    _pincode = '';
    _altName = '';
    _altMobile = '';
    _altRelation = null;
    _company = '';
    _gstin = '';
    _contactErrorMessage = null;
    _contactInvalidFields = <String>{};
    _isSubmittingBooking = false;
    _bookingSubmissionError = null;
    _lastCreatedBooking = null;
    _isDetailLoading = false;
    _bookingDetailError = null;
    _loadedBookingDetail = null;
    _isCancellingBooking = false;
    _cancelBookingError = null;
    _isPayingAdvance = false;
    _advancePaymentError = null;
    _agreeToTerms = true;
    _termsValidationError = false;
    _amount = '';
    _selectedPaymentMethod = null;
    _remainingSeconds = defaultPaymentSeconds;
    _isDownloadingInvoice = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _paymentTimer?.cancel();
    super.dispose();
  }
}

