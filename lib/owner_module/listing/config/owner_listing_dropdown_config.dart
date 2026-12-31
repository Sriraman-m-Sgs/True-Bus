/// Represents a configurable dropdown or multi-select option backed by a
/// future backend list API (`type: 2508`).
///
/// [id] remains `null` until API `2508` populates real backend identifiers,
/// ensuring zero fabricated numeric IDs are hardcoded in the client.
class OwnerListingDropdownOption {
  final String label;
  final String? id;

  const OwnerListingDropdownOption({
    required this.label,
    this.id,
  });
}

/// Centralized, isolated dropdown and amenity option configuration for the
/// Owner Vehicle Listing workflow (`true-bus.in/add_bus.php` & API `2512`).
///
/// Options can be replaced later from API `2508` (`list_id` 899–904) via
/// [configure] without rewriting listing widgets.
class OwnerListingDropdownConfig {
  OwnerListingDropdownConfig._();

  static const int vehicleCategoryListId = 899;
  static const int acTypeListId = 900;
  static const int seatingLayoutListId = 901;
  static const int fuelTypeListId = 902;
  static const int amenitiesListId = 903;
  static const int listingStatusListId = 904;
  static const int tripTypeListId = 905;
  static const int tripPurposeListId = 906;
  static const int bookingForListId = 907;
  static const int altRelationListId = 908;
  static const int bookingStatusListId = 909;
  static const int paymentMethodListId = 910;
  static const int sortListId = 911;

  static const String defaultListingStatus = 'Active';

  static const List<OwnerListingDropdownOption> _defaultVehicleCategories = [
    OwnerListingDropdownOption(label: 'Tourist Bus'),
    OwnerListingDropdownOption(label: 'Tempo Traveller'),
    OwnerListingDropdownOption(label: 'Mini Bus'),
    OwnerListingDropdownOption(label: 'Luxury Van'),
    OwnerListingDropdownOption(label: 'Sleeper Coach'),
  ];

  static const List<OwnerListingDropdownOption> _defaultAcTypes = [
    OwnerListingDropdownOption(label: 'AC'),
    OwnerListingDropdownOption(label: 'Non-AC'),
  ];

  static const List<OwnerListingDropdownOption> _defaultSeatingLayouts = [
    OwnerListingDropdownOption(label: '2+2 Pushback'),
    OwnerListingDropdownOption(label: '2+1 Recliner'),
    OwnerListingDropdownOption(label: '1+1 Captain Chairs'),
    OwnerListingDropdownOption(label: 'Sleeper + Seater'),
    OwnerListingDropdownOption(label: 'Normal Seater'),
  ];

  static const List<OwnerListingDropdownOption> _defaultFuelTypes = [
    OwnerListingDropdownOption(label: 'Diesel (BS-VI)'),
    OwnerListingDropdownOption(label: 'Petrol'),
    OwnerListingDropdownOption(label: 'CNG'),
    OwnerListingDropdownOption(label: 'Electric'),
  ];

  static const List<OwnerListingDropdownOption> _defaultAmenities = [
    OwnerListingDropdownOption(label: 'USB Ports'),
    OwnerListingDropdownOption(label: 'LED TV Audio'),
    OwnerListingDropdownOption(label: 'Fast Wi-Fi'),
    OwnerListingDropdownOption(label: 'Water Bottles'),
    OwnerListingDropdownOption(label: 'First Aid Kit'),
    OwnerListingDropdownOption(label: 'Fire Safety'),
    OwnerListingDropdownOption(label: 'Pushback Seats'),
    OwnerListingDropdownOption(label: 'Luggage Space'),
    OwnerListingDropdownOption(label: 'Music System'),
    OwnerListingDropdownOption(label: 'GPS Tracking'),
  ];

  static const List<OwnerListingDropdownOption> _defaultListingStatuses = [
    OwnerListingDropdownOption(label: 'Active'),
    OwnerListingDropdownOption(label: 'Paused'),
    OwnerListingDropdownOption(label: 'Under Maintenance'),
  ];

  static const Map<String, String> busUpdateStatusCodeMap = {
    'active': '1',
    'paused': '2',
    'under maintenance': '3',
    'maintenance': '3',
  };

  /// API `2508` list ID `910` fallback mapping for API `2525` (`payment_method`).
  static const Map<String, String> paymentMethodCodeMap = {
    'upi': '1',
    'card': '2',
    'net banking': '3',
    'netbanking': '3',
    'net_banking': '3',
  };

  static List<OwnerListingDropdownOption> _vehicleCategories =
      _defaultVehicleCategories;
  static List<OwnerListingDropdownOption> _acTypes = _defaultAcTypes;
  static List<OwnerListingDropdownOption> _seatingLayouts =
      _defaultSeatingLayouts;
  static List<OwnerListingDropdownOption> _fuelTypes = _defaultFuelTypes;
  static List<OwnerListingDropdownOption> _amenities = _defaultAmenities;
  static List<OwnerListingDropdownOption> _listingStatuses =
      _defaultListingStatuses;
  static List<OwnerListingDropdownOption> _tripTypes =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _tripPurposes =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _bookingFors =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _altRelations =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _bookingStatuses =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _paymentMethods =
      const <OwnerListingDropdownOption>[];
  static List<OwnerListingDropdownOption> _sortOptions =
      const <OwnerListingDropdownOption>[];
  static bool _hasRemoteOptions = false;

  static bool get hasRemoteOptions => _hasRemoteOptions;

  static bool get hasBookingDropdownOptions => _tripTypes.isNotEmpty;

  static bool get hasBookingStatusOptions => _bookingStatuses.isNotEmpty;

  static bool get hasPaymentMethodOptions => _paymentMethods.isNotEmpty;

  static List<OwnerListingDropdownOption> get vehicleCategoryEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_vehicleCategories);
  static List<OwnerListingDropdownOption> get acTypeEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_acTypes);
  static List<OwnerListingDropdownOption> get seatingLayoutEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_seatingLayouts);
  static List<OwnerListingDropdownOption> get fuelTypeEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_fuelTypes);
  static List<OwnerListingDropdownOption> get amenityEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_amenities);
  static List<OwnerListingDropdownOption> get listingStatusEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_listingStatuses);
  static List<OwnerListingDropdownOption> get tripTypeEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_tripTypes);
  static List<OwnerListingDropdownOption> get tripPurposeEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_tripPurposes);
  static List<OwnerListingDropdownOption> get bookingForEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_bookingFors);
  static List<OwnerListingDropdownOption> get altRelationEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_altRelations);
  static List<OwnerListingDropdownOption> get bookingStatusEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_bookingStatuses);
  static List<OwnerListingDropdownOption> get paymentMethodEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_paymentMethods);
  static List<OwnerListingDropdownOption> get sortEntries =>
      List<OwnerListingDropdownOption>.unmodifiable(_sortOptions);

  static List<String> get vehicleCategoryOptions => _vehicleCategories
      .map((entry) => entry.label)
      .toList(growable: false);

  static List<String> get acTypeOptions =>
      _acTypes.map((entry) => entry.label).toList(growable: false);

  static List<String> get seatingLayoutOptions =>
      _seatingLayouts.map((entry) => entry.label).toList(growable: false);

  static List<String> get fuelTypeOptions =>
      _fuelTypes.map((entry) => entry.label).toList(growable: false);

  static List<String> get amenitiesOptions =>
      _amenities.map((entry) => entry.label).toList(growable: false);

  static List<String> get listingStatusOptions =>
      _listingStatuses.map((entry) => entry.label).toList(growable: false);
  static List<String> get sortOptions =>
      _sortOptions.map((entry) => entry.label).toList(growable: false);

  static String? resolveIdForLabel(
    List<OwnerListingDropdownOption> entries,
    String rawLabel,
  ) {
    final trimmed = rawLabel.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    for (final entry in entries) {
      final entryLower = entry.label.trim().toLowerCase();
      final matches = entryLower == lower ||
          (lower == 'maintenance' && entryLower == 'under maintenance') ||
          (lower == 'under maintenance' && entryLower == 'maintenance');
      if (matches) {
        final id = entry.id?.trim() ?? '';
        return id.isNotEmpty ? id : null;
      }
    }
    return null;
  }

  static String? resolveLabelForId(
    List<OwnerListingDropdownOption> entries,
    String rawId,
  ) {
    final trimmedId = rawId.trim();
    if (trimmedId.isEmpty) return null;
    for (final entry in entries) {
      if ((entry.id?.trim() ?? '') == trimmedId) {
        return entry.label;
      }
    }
    return null;
  }

  /// Resolves the API `2513` numeric status code (`1` Active, `2` Paused,
  /// `3` Under Maintenance), preferring loaded API `2508` IDs when available.
  static String? resolveBusStatusCode(String rawStatus) {
    final fromConfig = resolveIdForLabel(_listingStatuses, rawStatus);
    if (fromConfig != null) return fromConfig;
    final lower = rawStatus.trim().toLowerCase();
    return busUpdateStatusCodeMap[lower];
  }

  static String? _resolveFromEntriesOrAliases(
    List<OwnerListingDropdownOption> entries,
    String rawValue, {
    required Map<String, List<String>> labelAliases,
  }) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return null;
    if (RegExp(r'^\d+$').hasMatch(trimmed)) return trimmed;
    if (entries.isEmpty) return null;

    final exact = resolveIdForLabel(entries, trimmed);
    if (exact != null) return exact;

    final lower = trimmed.toLowerCase();
    final aliases = labelAliases[lower] ?? <String>[lower];
    for (final candidate in aliases) {
      final resolved = resolveIdForLabel(entries, candidate);
      if (resolved != null) return resolved;
    }
    return null;
  }

  /// Resolves list ID `905` (`trip_type`) numeric value from API `2508`.
  static String? resolveTripTypeId(String rawTripType) {
    return _resolveFromEntriesOrAliases(
      _tripTypes,
      rawTripType,
      labelAliases: const {
        'round trip': ['round trip'],
        'one way': ['one way'],
        'local trip': ['local / hourly', 'local trip', 'local'],
        'local / hourly': ['local / hourly', 'local trip'],
        'outstation': ['outstation'],
      },
    );
  }

  /// Resolves list ID `906` (`trip_purpose`) numeric value from API `2508`.
  static String? resolveTripPurposeId(String rawPurpose) {
    return _resolveFromEntriesOrAliases(
      _tripPurposes,
      rawPurpose,
      labelAliases: const {
        'family trip': ['family trip'],
        'wedding & event': ['wedding / function', 'wedding & event'],
        'wedding / function': ['wedding / function', 'wedding & event'],
        'temple tours': ['temple / devotional', 'temple tours'],
        'temple / devotional': ['temple / devotional', 'temple tours'],
        'college trips': ['college / school tour', 'college trips'],
        'college / school tour': ['college / school tour', 'college trips'],
        'corporate team': ['corporate outing', 'corporate team'],
        'corporate outing': ['corporate outing', 'corporate team'],
        'weekend getaway': ['weekend getaway'],
      },
    );
  }

  /// Resolves list ID `907` (`booking_for`) numeric value from API `2508`.
  static String? resolveBookingForId(String rawBookingFor) {
    return _resolveFromEntriesOrAliases(
      _bookingFors,
      rawBookingFor,
      labelAliases: const {},
    );
  }

  /// Resolves list ID `908` (`alt_relation`) numeric value from API `2508`.
  static String? resolveAltRelationId(String rawRelation) {
    return _resolveFromEntriesOrAliases(
      _altRelations,
      rawRelation,
      labelAliases: const {},
    );
  }

  /// Resolves list ID `909` (`booking_status`) numeric value from API `2508`.
  static String? resolveBookingStatusId(String rawStatus) {
    return _resolveFromEntriesOrAliases(
      _bookingStatuses,
      rawStatus,
      labelAliases: const {
        'pending': ['pending', 'requested'],
        'accepted': ['accepted', 'approved'],
        'confirmed': ['confirmed'],
        'rejected': ['rejected', 'declined'],
        'cancelled': ['cancelled', 'canceled'],
        'completed': ['completed'],
      },
    );
  }

  /// Resolves list ID `910` (`payment_method`: 1=UPI, 2=Card, 3=Net Banking)
  /// numeric value for API `2525`, preferring API `2508` entries when loaded.
  static String? resolvePaymentMethodId(String rawPaymentMethod) {
    final trimmed = rawPaymentMethod.trim();
    if (trimmed.isEmpty) return null;
    if (RegExp(r'^\d+$').hasMatch(trimmed)) return trimmed;
    final fromConfig = _resolveFromEntriesOrAliases(
      _paymentMethods,
      trimmed,
      labelAliases: const {
        'upi': ['upi'],
        'card': ['card'],
        'net banking': ['net banking', 'netbanking', 'net_banking'],
        'netbanking': ['net banking', 'netbanking'],
        'net_banking': ['net banking', 'netbanking'],
      },
    );
    if (fromConfig != null) return fromConfig;
    return paymentMethodCodeMap[trimmed.toLowerCase()];
  }

  /// Resolves display label (`UPI`, `Card`, `Net Banking`) for a payment method
  /// ID or name using list ID `910`.
  static String? resolvePaymentMethodLabel(String rawValue) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return null;
    final fromConfig = resolveLabelForId(_paymentMethods, trimmed);
    if (fromConfig != null) return fromConfig;
    switch (trimmed.toLowerCase()) {
      case '1':
      case 'upi':
        return 'UPI';
      case '2':
      case 'card':
        return 'Card';
      case '3':
      case 'net banking':
      case 'netbanking':
      case 'net_banking':
        return 'Net Banking';
      default:
        return trimmed;
    }
  }

  /// Allows replacing display options with dynamic API `2508`
  /// options or test fixtures without altering UI widgets.
  static void configure({
    List<OwnerListingDropdownOption>? vehicleCategories,
    List<OwnerListingDropdownOption>? acTypes,
    List<OwnerListingDropdownOption>? seatingLayouts,
    List<OwnerListingDropdownOption>? fuelTypes,
    List<OwnerListingDropdownOption>? amenities,
    List<OwnerListingDropdownOption>? listingStatuses,
    List<OwnerListingDropdownOption>? tripTypes,
    List<OwnerListingDropdownOption>? tripPurposes,
    List<OwnerListingDropdownOption>? bookingFors,
    List<OwnerListingDropdownOption>? altRelations,
    List<OwnerListingDropdownOption>? bookingStatuses,
    List<OwnerListingDropdownOption>? paymentMethods,
    List<OwnerListingDropdownOption>? sortOptions,
    bool markAsRemoteLoaded = false,
  }) {
    if (vehicleCategories != null && vehicleCategories.isNotEmpty) {
      _vehicleCategories = List<OwnerListingDropdownOption>.unmodifiable(
        vehicleCategories,
      );
    }
    if (acTypes != null && acTypes.isNotEmpty) {
      _acTypes = List<OwnerListingDropdownOption>.unmodifiable(acTypes);
    }
    if (seatingLayouts != null && seatingLayouts.isNotEmpty) {
      _seatingLayouts = List<OwnerListingDropdownOption>.unmodifiable(
        seatingLayouts,
      );
    }
    if (fuelTypes != null && fuelTypes.isNotEmpty) {
      _fuelTypes = List<OwnerListingDropdownOption>.unmodifiable(fuelTypes);
    }
    if (amenities != null && amenities.isNotEmpty) {
      _amenities = List<OwnerListingDropdownOption>.unmodifiable(amenities);
    }
    if (listingStatuses != null && listingStatuses.isNotEmpty) {
      _listingStatuses = List<OwnerListingDropdownOption>.unmodifiable(
        listingStatuses,
      );
    }
    if (tripTypes != null && tripTypes.isNotEmpty) {
      _tripTypes = List<OwnerListingDropdownOption>.unmodifiable(tripTypes);
    }
    if (tripPurposes != null && tripPurposes.isNotEmpty) {
      _tripPurposes = List<OwnerListingDropdownOption>.unmodifiable(
        tripPurposes,
      );
    }
    if (bookingFors != null && bookingFors.isNotEmpty) {
      _bookingFors = List<OwnerListingDropdownOption>.unmodifiable(bookingFors);
    }
    if (altRelations != null && altRelations.isNotEmpty) {
      _altRelations = List<OwnerListingDropdownOption>.unmodifiable(
        altRelations,
      );
    }
    if (bookingStatuses != null && bookingStatuses.isNotEmpty) {
      _bookingStatuses = List<OwnerListingDropdownOption>.unmodifiable(
        bookingStatuses,
      );
    }
    if (paymentMethods != null && paymentMethods.isNotEmpty) {
      _paymentMethods = List<OwnerListingDropdownOption>.unmodifiable(
        paymentMethods,
      );
    }
    if (sortOptions != null && sortOptions.isNotEmpty) {
      _sortOptions = List<OwnerListingDropdownOption>.unmodifiable(sortOptions);
    }
    if (markAsRemoteLoaded) {
      _hasRemoteOptions = true;
    }
  }

  static void resetToDefaults() {
    _vehicleCategories = _defaultVehicleCategories;
    _acTypes = _defaultAcTypes;
    _seatingLayouts = _defaultSeatingLayouts;
    _fuelTypes = _defaultFuelTypes;
    _amenities = _defaultAmenities;
    _listingStatuses = _defaultListingStatuses;
    _tripTypes = const <OwnerListingDropdownOption>[];
    _tripPurposes = const <OwnerListingDropdownOption>[];
    _bookingFors = const <OwnerListingDropdownOption>[];
    _altRelations = const <OwnerListingDropdownOption>[];
    _bookingStatuses = const <OwnerListingDropdownOption>[];
    _paymentMethods = const <OwnerListingDropdownOption>[];
    _sortOptions = const <OwnerListingDropdownOption>[];
    _hasRemoteOptions = false;
  }
}

