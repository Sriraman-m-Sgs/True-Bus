import 'package:flutter/foundation.dart';
import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';
import 'package:true_travels/owner_module/listing/models/bus_list_models.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/bus_api_service.dart';
import 'package:true_travels/traveller_module/features/vehicles/models/customer_vehicle_model.dart';

/// Manages Traveller Home navigation index, live search, filter selections, and vehicle catalog data.
class TravellerHomeProvider extends ChangeNotifier {
  static const String categoryBus = 'Bus';
  static const String categoryTempoTraveller = 'Tempo Traveller';
  static const String categoryVan = 'Van';
  static const String categoryUrbania = 'Urbania';

  /// Ordered Traveller Home category definitions preserving image assets & keys.
  static const List<String> homeCategoriesOrder = [
    categoryBus,
    categoryTempoTraveller,
    categoryVan,
    categoryUrbania,
  ];

  static const Map<String, List<String>> _categorySearchKeywords = {
    categoryBus: ['bus', 'tourist bus', 'luxury bus'],
    categoryTempoTraveller: [
      'tempo traveller',
      'tempo traveler',
      'tempo',
      'traveler',
      'traveller',
    ],
    categoryVan: ['van', 'coach van'],
    categoryUrbania: ['urbania'],
  };

  int _currentNavIndex = 0;
  String? _selectedCatalogCategory;
  int _homeHostMountCount = 0;
  String _searchQuery = '';

  // Filter State
  String _selectedVehicleType = 'All';
  String _selectedAcType = 'Any';
  String _selectedCapacity = 'Any';
  Set<String> _selectedAmenities = {'All'};
  String _selectedFuelType = 'Any';

  // Runtime vehicle lists come exclusively from API 2515 (`_publicBuses`).
  // These internal lists remain empty in production and exist only for explicit
  // widget/unit-test fixture injection via [setHomeVehicles]/[setCatalogVehicles].
  List<Map<String, dynamic>> _homeVehicles = const <Map<String, dynamic>>[];

  List<Map<String, dynamic>> _catalogVehicles = const <Map<String, dynamic>>[];

  int get currentNavIndex => _currentNavIndex;
  String? get selectedCatalogCategory => _selectedCatalogCategory;
  bool get hasHomeHostMounted => _homeHostMountCount > 0;

  void setHomeHostMounted(bool mounted) {
    if (mounted) {
      _homeHostMountCount++;
    } else if (_homeHostMountCount > 0) {
      _homeHostMountCount--;
    }
  }
  String get searchQuery => _searchQuery;
  String get normalizedSearchQuery => normalizeSearchText(_searchQuery);
  bool get hasSearchQuery => normalizedSearchQuery.isNotEmpty;
  String get selectedVehicleType => _selectedVehicleType;
  String get selectedAcType => _selectedAcType;
  String get selectedCapacity => _selectedCapacity;
  Set<String> get selectedAmenities => Set.unmodifiable(_selectedAmenities);
  String get selectedFuelType => _selectedFuelType;
  bool get hasActiveAdvancedFilters =>
      _selectedVehicleType != 'All' ||
      _selectedAcType != 'Any' ||
      _selectedCapacity != 'Any' ||
      (_selectedAmenities.isNotEmpty && !_selectedAmenities.contains('All')) ||
      _selectedFuelType != 'Any';
  bool get hasActiveCatalogFilters =>
      hasActiveAdvancedFilters ||
      (_selectedCatalogCategory?.trim().isNotEmpty ?? false) ||
      (_selectedPublicCity?.trim().isNotEmpty ?? false) ||
      (_selectedPublicMinSeats?.trim().isNotEmpty ?? false) ||
      (_selectedPublicMaxPrice?.trim().isNotEmpty ?? false) ||
      _selectedPublicSortId != null;
  List<Map<String, dynamic>> get catalogVehicles => _catalogVehicles
      .where(
        (item) => CustomerVehicleModel.isCustomerDiscoverableMap(item),
      )
      .toList(growable: false);
  List<Map<String, dynamic>> get homeVehicles => _homeVehicles
      .where(
        (item) => CustomerVehicleModel.isCustomerDiscoverableMap(item),
      )
      .toList(growable: false);
  List<CustomerVehicleModel> get homeVehicleModels =>
      homeVehicles.map(CustomerVehicleModel.fromMap).toList(growable: false);
  List<CustomerVehicleModel> get catalogVehicleModels => catalogVehicles
      .map(CustomerVehicleModel.fromMap)
      .toList(growable: false);

  /// Normalizes free-text queries and field strings for consistent matching.
  static String normalizeSearchText(String text) {
    return text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Normalizes either an Owner vehicle type (`Luxury Bus`, `Traveler`,
  /// `Coach Van`, `Urbania`), a Traveller category (`Bus`, `Tempo Traveller`,
  /// `Van`, `Urbania`), or legacy stored categories into the canonical
  /// Traveller display category.
  static String? normalizeCategory(String? rawCategory) {
    if (rawCategory == null) return null;
    return OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
      rawCategory,
    );
  }

  /// Resolves the canonical Traveller category from explicit vehicle metadata
  /// (`ownerVehicleType`, `vehicle_type`, `vehicleType`, or `category`), without
  /// guessing from vehicle titles or image filenames.
  static String? resolveVehicleCategory(Map<String, dynamic> item) {
    final candidates = <Object?>[
      item['ownerVehicleType'],
      item['vehicle_type'],
      item['vehicleType'],
      item['category'],
    ];
    for (final candidate in candidates) {
      if (candidate is String && candidate.trim().isNotEmpty) {
        final resolved = normalizeCategory(candidate);
        if (resolved != null) return resolved;
      }
    }
    return null;
  }

  /// Returns canonical Home categories matching [query], preserving UI order.
  static List<String> matchingCategoriesForSearch(String query) {
    final q = normalizeSearchText(query);
    if (q.isEmpty) return homeCategoriesOrder;

    final normalizedAliasCategory = normalizeCategory(q);
    final matches = <String>[];
    for (final category in homeCategoriesOrder) {
      if (normalizedAliasCategory == category) {
        matches.add(category);
        continue;
      }
      final keywords = _categorySearchKeywords[category] ?? const <String>[];
      final hit = keywords.any((kw) {
        if (kw == q || kw.startsWith(q)) return true;
        if (kw.split(' ').any((word) => word.startsWith(q))) return true;
        if (q.length >= 2 && q.contains(kw)) return true;
        return false;
      });
      if (hit) {
        matches.add(category);
      }
    }
    return matches;
  }

  /// Home category images currently matching [_searchQuery]. Falls back to the
  /// categories of matching Home vehicles when a non-category keyword (such as
  /// an amenity or title) is searched.
  List<String> get filteredHomeCategories {
    if (!hasSearchQuery) return homeCategoriesOrder;
    final directMatches = matchingCategoriesForSearch(_searchQuery);
    if (directMatches.isNotEmpty) return directMatches;

    final matchedVehicleCategories = filteredHomeVehicles
        .map(resolveVehicleCategory)
        .whereType<String>()
        .toSet();
    return homeCategoriesOrder
        .where(matchedVehicleCategories.contains)
        .toList(growable: false);
  }

  /// Home "Where To Go" vehicles filtered by visibility eligibility,
  /// [_searchQuery], and any active advanced filters.
  List<Map<String, dynamic>> get filteredHomeVehicles => filterVehicles(
    _homeVehicles,
    query: _searchQuery,
    applyAdvancedFilters: true,
  );

  List<CustomerVehicleModel> get filteredHomeVehicleModels =>
      filteredHomeVehicles
          .map(CustomerVehicleModel.fromMap)
          .toList(growable: false);

  /// Returns vehicles matching [_selectedCatalogCategory], or the full fleet
  /// when no Home category filter is active.
  List<Map<String, dynamic>> get filteredCatalogVehicles =>
      filterVehiclesByCategory(_selectedCatalogCategory);

  List<CustomerVehicleModel> get filteredCatalogVehicleModels =>
      filteredCatalogVehicles
          .map(CustomerVehicleModel.fromMap)
          .toList(growable: false);

  /// Returns vehicles matching [category], visibility eligibility, and active filters.
  List<Map<String, dynamic>> filterVehiclesByCategory(String? category) {
    return filterVehicles(
      _catalogVehicles,
      category: category,
      applyAdvancedFilters: true,
    );
  }

  List<CustomerVehicleModel> filterVehicleModelsByCategory(String? category) {
    return filterVehiclesByCategory(category)
        .map(CustomerVehicleModel.fromMap)
        .toList(growable: false);
  }

  /// Resolves a known [CustomerVehicleModel] by exact `vehicle_id` / `id` from
  /// live API `2515` [publicBusModels] or eligible test-injected inventories
  /// without matching pending, rejected, or unverified mock entries.
  CustomerVehicleModel? findVehicleById(String? vehicleId) {
    final trimmed = (vehicleId ?? '').trim();
    if (trimmed.isEmpty) return null;
    for (final model in publicBusModels) {
      if ((model.vehicleId ?? '').trim() == trimmed) {
        return model;
      }
    }
    for (final item in <Map<String, dynamic>>[
      ...catalogVehicles,
      ...homeVehicles,
    ]) {
      final itemId = (item['vehicle_id'] ?? item['id'])?.toString().trim();
      if (itemId == trimmed) {
        return CustomerVehicleModel.fromMap(item);
      }
    }
    return null;
  }

  /// Filters live API `2515` [publicBuses] by search query and advanced
  /// filter state for Home "Where To Go" without falling back to demo records.
  List<CustomerVehicleModel> get filteredPublicHomeModels {
    if (_publicBuses.isEmpty) return const <CustomerVehicleModel>[];
    final normalizedQuery = normalizeSearchText(_searchQuery);
    return _publicBuses
        .where((bus) {
          final map = bus.toCustomerVehicleModel().toMap();
          if (normalizedQuery.isNotEmpty &&
              !matchesVehicleSearch(map, normalizedQuery)) {
            return false;
          }
          if (!matchesAdvancedFilters(map)) {
            return false;
          }
          return true;
        })
        .map((bus) => bus.toCustomerVehicleModel())
        .toList(growable: false);
  }

  /// Reusable filtering pipeline shared across Home vehicles and Vehicle
  /// catalog records. Enforces approval/verification eligibility before matching
  /// category, search text, and advanced filters.
  List<Map<String, dynamic>> filterVehicles(
    List<Map<String, dynamic>> source, {
    String? category,
    String? query,
    bool applyAdvancedFilters = false,
    bool requireExplicitApproval = false,
  }) {
    final targetCategory = normalizeCategory(category);
    final normalizedQuery = query == null ? '' : normalizeSearchText(query);

    return source
        .where((item) {
          if (!CustomerVehicleModel.isCustomerDiscoverableMap(
            item,
            requireExplicitApproval: requireExplicitApproval,
          )) {
            return false;
          }
          if (targetCategory != null &&
              resolveVehicleCategory(item) != targetCategory) {
            return false;
          }
          if (normalizedQuery.isNotEmpty &&
              !matchesVehicleSearch(item, normalizedQuery)) {
            return false;
          }
          if (applyAdvancedFilters && !matchesAdvancedFilters(item)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  /// Matches [item] against [query] using only genuinely available fields:
  /// `title`, `category`, `ownerVehicleType`/`vehicle_type`/`vehicleType`,
  /// existing `tags`, existing `features`/`feature`, optional `description`, and
  /// canonical category alias mapping.
  bool matchesVehicleSearch(Map<String, dynamic> item, String query) {
    final q = normalizeSearchText(query);
    if (q.isEmpty) return true;

    final resolvedCategory = resolveVehicleCategory(item);
    if (resolvedCategory != null &&
        matchingCategoriesForSearch(q).contains(resolvedCategory)) {
      return true;
    }

    final searchableValues = <String>[];
    for (final key in const [
      'title',
      'vehicleName',
      'vehicle_name',
      'category',
      'ownerVehicleType',
      'vehicle_type',
      'vehicleType',
      'regNumber',
      'reg_number',
      'fuelType',
      'fuel_type',
      'acFacilityType',
      'ac_facility_type',
      'feature',
      'description',
    ]) {
      final value = item[key];
      if (value is String && value.trim().isNotEmpty) {
        searchableValues.add(value);
      }
    }
    if (resolvedCategory != null) {
      searchableValues.add(resolvedCategory);
    }

    for (final listKey in const [
      'serviceAreas',
      'service_areas',
      'tripTypes',
      'trip_types',
    ]) {
      final listVal = item[listKey];
      if (listVal is List) {
        for (final entry in listVal) {
          if (entry is String && entry.trim().isNotEmpty) {
            searchableValues.add(entry);
          }
        }
      }
    }

    final tags = item['tags'];
    if (tags is List) {
      for (final tag in tags) {
        if (tag is Map && tag['label'] is String) {
          searchableValues.add(tag['label'] as String);
        } else if (tag is String) {
          searchableValues.add(tag);
        }
      }
    }

    final features = item['features'];
    if (features is List) {
      for (final feature in features) {
        if (feature is Map && feature['name'] is String) {
          searchableValues.add(feature['name'] as String);
        } else if (feature is String) {
          searchableValues.add(feature);
        }
      }
    }

    final amenities = item['amenities'];
    if (amenities is List) {
      for (final amenity in amenities) {
        if (amenity is String) {
          searchableValues.add(amenity);
        }
      }
    }

    return searchableValues.any((text) {
      final normalized = normalizeSearchText(text);
      return normalized.isNotEmpty && normalized.contains(q);
    });
  }

  /// Evaluates the four advanced Filter Vehicles selections against [item]
  /// without fabricating missing attributes.
  bool matchesAdvancedFilters(Map<String, dynamic> item) {
    if (_selectedVehicleType != 'All') {
      final typeQuery = normalizeSearchText(_selectedVehicleType);
      final title = normalizeSearchText((item['title'] as String?) ?? '');
      final ownerType = normalizeSearchText(
        (item['ownerVehicleType'] as String?) ??
            (item['vehicle_type'] as String?) ??
            (item['vehicleType'] as String?) ??
            '',
      );
      final rawCategory = normalizeSearchText(
        (item['category'] as String?) ?? '',
      );
      final resolvedCategory = resolveVehicleCategory(item);

      bool typeMatches;
      if (typeQuery == 'mini bus') {
        typeMatches =
            title.contains('mini bus') ||
            ownerType.contains('mini bus') ||
            rawCategory == 'mini bus';
      } else {
        final mappedFilterCategory = normalizeCategory(_selectedVehicleType);
        typeMatches =
            title.contains(typeQuery) ||
            ownerType == typeQuery ||
            rawCategory == typeQuery ||
            (mappedFilterCategory != null &&
                resolvedCategory == mappedFilterCategory);
      }
      if (!typeMatches) return false;
    }

    if (_selectedAcType != 'Any') {
      final targetAc = normalizeSearchText(_selectedAcType);
      final rawAc = normalizeSearchText(
        (item['acFacilityType'] as String?) ??
            (item['ac_type_name'] as String?) ??
            (item['acType'] as String?) ??
            (item['ac_type'] as String?) ??
            '',
      );
      final bool? hasAcBool = item['hasAc'] is bool ? item['hasAc'] as bool : null;
      final bool wantsNonAc =
          targetAc == 'non-ac' || targetAc == 'non ac' || targetAc == 'no ac';
      final bool wantsAc = targetAc == 'ac' || targetAc == 'air conditioned';
      bool acMatches;
      if (wantsNonAc) {
        acMatches = rawAc.contains('non') || (rawAc.isEmpty && hasAcBool == false);
      } else if (wantsAc) {
        acMatches = (rawAc.contains('ac') && !rawAc.contains('non')) ||
            (rawAc.isEmpty && hasAcBool == true);
      } else {
        acMatches = rawAc == targetAc;
      }
      if (!acMatches) return false;
    }

    if (_selectedCapacity != 'Any') {
      final seats = _extractSeatCount(item);
      if (seats == null) return false;
      final bool capacityMatches = switch (_selectedCapacity) {
        '10-20 Seats' => seats >= 10 && seats <= 20,
        '25-35 Seats' => seats >= 25 && seats <= 35,
        '40-50+ Seats' => seats >= 40,
        _ => true,
      };
      if (!capacityMatches) return false;
    }

    final requiredAmenities = _selectedAmenities
        .where((a) => normalizeSearchText(a) != 'all')
        .toList(growable: false);
    if (requiredAmenities.isNotEmpty) {
      final itemAmenities = _extractAmenityTokens(item);
      for (final req in requiredAmenities) {
        if (!_matchesAmenity(req, itemAmenities)) return false;
      }
    }

    if (_selectedFuelType != 'Any') {
      final fuel = (item['fuelType'] ?? item['fuel_type']) as String?;
      if (fuel == null || !_matchesFuelType(_selectedFuelType, fuel)) {
        return false;
      }
    }

    return true;
  }

  static bool _matchesFuelType(String selected, String itemFuel) {
    final normSelected = normalizeSearchText(selected);
    final normItem = normalizeSearchText(itemFuel);
    if (normSelected.isEmpty || normItem.isEmpty) return false;
    if (normSelected == normItem) return true;
    // Match base fuel token cleanly (e.g. 'Diesel (BS-VI)' <-> 'Diesel').
    final baseSelected = normSelected.split('(').first.trim();
    final baseItem = normItem.split('(').first.trim();
    return baseSelected.isNotEmpty && baseSelected == baseItem;
  }

  static int? _extractSeatCount(Map<String, dynamic> item) {
    final direct = item['seatingCapacity'] ?? item['seating_capacity'] ?? item['seats'];
    if (direct is int) return direct;
    if (direct is String) {
      final match = RegExp(r'\d+').firstMatch(direct);
      if (match != null) return int.tryParse(match.group(0)!);
    }
    final tags = item['tags'];
    if (tags is List) {
      for (final tag in tags) {
        final label = tag is Map ? tag['label']?.toString() : tag?.toString();
        if (label != null && label.toLowerCase().contains('seat')) {
          final match = RegExp(r'\d+').firstMatch(label);
          if (match != null) return int.tryParse(match.group(0)!);
        }
      }
    }
    return null;
  }

  static List<String> _extractAmenityTokens(Map<String, dynamic> item) {
    final result = <String>[];
    final amenities = item['amenities'];
    if (amenities is List) {
      for (final a in amenities) {
        if (a != null) result.add(normalizeSearchText(a.toString()));
      }
    }
    final features = item['features'];
    if (features is List) {
      for (final f in features) {
        final name = f is Map ? f['name']?.toString() : f?.toString();
        if (name != null) result.add(normalizeSearchText(name));
      }
    }
    final tags = item['tags'];
    if (tags is List) {
      for (final t in tags) {
        final label = t is Map ? t['label']?.toString() : t?.toString();
        if (label != null) result.add(normalizeSearchText(label));
      }
    }
    final feature = item['feature'];
    if (feature is String && feature.trim().isNotEmpty) {
      result.add(normalizeSearchText(feature));
    }
    return result;
  }

  static bool _matchesAmenity(String requiredAmenity, List<String> available) {
    final req = normalizeSearchText(requiredAmenity);
    final aliases = <String>[req];
    if (req == 'air conditioned') {
      aliases.add('ac');
    } else if (req == 'charging' || req == 'charging points') {
      aliases.addAll(const ['charging', 'charging points', 'usb ports onboard']);
    } else if (req == 'reclining' || req == 'pushback seats') {
      aliases.addAll(const ['reclining', 'pushback seats', 'push back seats']);
    } else if (req == 'wi-fi') {
      aliases.add('wifi');
    }
    return available.any(
      (token) => aliases.any((alias) => token == alias || token.contains(alias)),
    );
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearchQuery() {
    if (_searchQuery.isEmpty) return;
    _searchQuery = '';
    notifyListeners();
  }

  void setHomeVehicles(List<Map<String, dynamic>> vehicles) {
    _homeVehicles = List<Map<String, dynamic>>.unmodifiable(vehicles);
    notifyListeners();
  }

  void setCatalogVehicles(List<Map<String, dynamic>> vehicles) {
    _catalogVehicles = List<Map<String, dynamic>>.unmodifiable(vehicles);
    notifyListeners();
  }

  void setNavIndex(int index) {
    final clamped = index.clamp(0, 3);
    final bool shouldClearCategory = _selectedCatalogCategory != null;
    if (_currentNavIndex == clamped && !shouldClearCategory) return;
    _currentNavIndex = clamped;
    _selectedCatalogCategory = null;
    notifyListeners();
  }

  void selectCategoryAndOpenVehicles(String category) {
    final resolved = normalizeCategory(category) ?? category.trim();
    if (_currentNavIndex == 2 && _selectedCatalogCategory == resolved) return;
    _selectedCatalogCategory = resolved.isEmpty ? null : resolved;
    _currentNavIndex = 2;
    notifyListeners();
  }

  void clearCatalogCategoryFilter() {
    if (_selectedCatalogCategory == null) return;
    _selectedCatalogCategory = null;
    notifyListeners();
  }

  void switchToHome() {
    setNavIndex(0);
  }

  void switchProfileActionTab(int index) {
    final target = (index == 2 || index == 3 || index == 4) ? 2 : 0;
    setNavIndex(target);
  }

  void applyFilters({
    required String vehicleType,
    String? acType,
    required String capacity,
    required Set<String> amenities,
    required String fuelType,
  }) {
    _selectedVehicleType = vehicleType;
    if (acType != null) {
      _selectedAcType = acType;
    }
    _selectedCapacity = capacity;
    _selectedAmenities = Set<String>.from(amenities);
    _selectedFuelType = fuelType;
    notifyListeners();
  }

  // API 2515 Public Bus List state
  List<BusSummaryItem> _publicBuses = const <BusSummaryItem>[];
  int _publicBusesCount = 0;
  bool _isPublicBusesLoading = false;
  String? _publicBusesError;
  bool _hasLoadedPublicBuses = false;
  String? _lastPublicBusRequestKey;
  Future<bool>? _publicBusInFlight;
  int _publicBusRequestEpoch = 0;

  String? _selectedPublicSortId;
  String? _selectedPublicCity;
  String? _selectedPublicMinSeats;
  String? _selectedPublicMaxPrice;

  List<BusSummaryItem> get publicBuses =>
      List<BusSummaryItem>.unmodifiable(_publicBuses);
  List<CustomerVehicleModel> get publicBusModels => _publicBuses
      .map((item) => item.toCustomerVehicleModel())
      .toList(growable: false);
  int get publicBusesCount => _publicBusesCount;
  bool get isPublicBusesLoading => _isPublicBusesLoading;
  String? get publicBusesError => _publicBusesError;
  bool get hasLoadedPublicBuses => _hasLoadedPublicBuses;
  String? get selectedPublicSortId => _selectedPublicSortId;
  String? get selectedPublicCity => _selectedPublicCity;
  String? get selectedPublicMinSeats => _selectedPublicMinSeats;
  String? get selectedPublicMaxPrice => _selectedPublicMaxPrice;

  void resetFilters() {
    _selectedVehicleType = 'All';
    _selectedAcType = 'Any';
    _selectedCapacity = 'Any';
    _selectedAmenities = {'All'};
    _selectedFuelType = 'Any';
    _selectedPublicSortId = null;
    _selectedPublicCity = null;
    _selectedPublicMinSeats = null;
    _selectedPublicMaxPrice = null;
    _lastPublicBusRequestKey = null;
    notifyListeners();
  }

  void setPublicSort(String? sortId) {
    final next = (sortId ?? '').trim();
    final normalized = next.isEmpty ? null : next;
    if (_selectedPublicSortId == normalized) return;
    _selectedPublicSortId = normalized;
    notifyListeners();
  }

  void setPublicAdvancedFilters({
    String? city,
    String? minSeats,
    String? maxPrice,
    String? sortId,
  }) {
    _selectedPublicCity =
        (city?.trim().isNotEmpty ?? false) ? city!.trim() : null;
    _selectedPublicMinSeats =
        (minSeats?.trim().isNotEmpty ?? false) ? minSeats!.trim() : null;
    _selectedPublicMaxPrice =
        (maxPrice?.trim().isNotEmpty ?? false) ? maxPrice!.trim() : null;
    if (sortId != null) {
      _selectedPublicSortId =
          sortId.trim().isNotEmpty ? sortId.trim() : null;
    }
    notifyListeners();
  }

  /// Atomically updates Catalog Filter Card selections so applying multiple
  /// filters notifies listeners once without triggering duplicate API requests.
  void setCatalogFilters({
    String? category,
    required String acType,
    String? city,
    String? sortId,
  }) {
    final normalizedCat =
        (category?.trim().isNotEmpty ?? false) ? category!.trim() : null;
    final trimmedAc = acType.trim();
    final normalizedAc = (trimmedAc.isEmpty ||
            trimmedAc.toLowerCase() == 'all' ||
            trimmedAc.toLowerCase() == 'any')
        ? 'Any'
        : trimmedAc;
    final normalizedCity =
        (city?.trim().isNotEmpty ?? false) ? city!.trim() : null;
    final normalizedSort =
        (sortId?.trim().isNotEmpty ?? false) ? sortId!.trim() : null;

    _selectedCatalogCategory = normalizedCat;
    _selectedVehicleType = 'All';
    _selectedAcType = normalizedAc;
    _selectedPublicCity = normalizedCity;
    _selectedPublicSortId = normalizedSort;
    notifyListeners();
  }

  /// Resolves an optional category label or numeric ID to an API `2508`
  /// list `899` ID without inventing hardcoded values.
  static String? resolvePublicCategoryId(String? rawCategory) {
    final trimmed = rawCategory?.trim() ?? '';
    if (trimmed.isEmpty ||
        trimmed.toLowerCase() == 'all' ||
        trimmed.toLowerCase() == 'all categories') {
      return null;
    }
    if (RegExp(r'^\d+$').hasMatch(trimmed)) return trimmed;

    final entries = OwnerListingDropdownConfig.vehicleCategoryEntries;
    final direct = OwnerListingDropdownConfig.resolveIdForLabel(entries, trimmed);
    if (direct != null) return direct;

    final lower = trimmed.toLowerCase();
    if (lower == 'bus') {
      return OwnerListingDropdownConfig.resolveIdForLabel(
        entries,
        'Tourist Bus',
      );
    }
    if (lower == 'van') {
      return OwnerListingDropdownConfig.resolveIdForLabel(
        entries,
        'Luxury Van',
      );
    }
    if (lower == 'tempo' || lower == 'traveler') {
      return OwnerListingDropdownConfig.resolveIdForLabel(
        entries,
        'Tempo Traveller',
      );
    }
    return null;
  }

  static String? resolvePublicAcTypeId(String? rawAcType) {
    final trimmed = rawAcType?.trim() ?? '';
    final lower = trimmed.toLowerCase();
    if (trimmed.isEmpty || lower == 'any' || lower == 'all') return null;
    if (RegExp(r'^\d+$').hasMatch(trimmed)) return trimmed;
    return OwnerListingDropdownConfig.resolveIdForLabel(
      OwnerListingDropdownConfig.acTypeEntries,
      trimmed,
    );
  }

  static String? _deriveMinSeatsFromCapacityFilter(String capacity) {
    switch (capacity.trim()) {
      case '10-20 Seats':
        return '10';
      case '25-35 Seats':
        return '25';
      case '40-50+ Seats':
        return '40';
      default:
        return null;
    }
  }

  /// Forces a fresh API `2515` fetch for the active Customer discovery filters
  /// and replaces stale results when the backend responds without error.
  Future<bool> refreshPublicBuses({
    String? query,
    String? category,
    String? acType,
    String? city,
    String? minSeats,
    String? maxPrice,
    String? sort,
  }) {
    return fetchPublicBuses(
      query: query,
      category: category,
      acType: acType,
      city: city,
      minSeats: minSeats,
      maxPrice: maxPrice,
      sort: sort,
      forceRefresh: true,
    );
  }

  /// Fetches publicly listed buses (`API 2515`) without sending Owner auth
  /// tokens, deduplicating in-flight requests and cached results unless
  /// [forceRefresh] is `true`.
  Future<bool> fetchPublicBuses({
    String? query,
    String? category,
    String? acType,
    String? city,
    String? minSeats,
    String? maxPrice,
    String? sort,
    bool forceRefresh = false,
  }) async {
    final String? effectiveQuery = query ??
        (_searchQuery.trim().isNotEmpty ? _searchQuery.trim() : null);
    final String? effectiveCategoryRaw = category ??
        (_selectedCatalogCategory?.trim().isNotEmpty == true
            ? _selectedCatalogCategory
            : (_selectedVehicleType != 'All' ? _selectedVehicleType : null));
    final String? effectiveCategory =
        resolvePublicCategoryId(effectiveCategoryRaw);
    final String? effectiveAcType = resolvePublicAcTypeId(
      acType ?? (_selectedAcType != 'Any' ? _selectedAcType : null),
    );
    final String? effectiveCity = (city?.trim().isNotEmpty ?? false)
        ? city!.trim()
        : _selectedPublicCity;
    final String? effectiveMinSeats = (minSeats?.trim().isNotEmpty ?? false)
        ? minSeats!.trim()
        : (_selectedPublicMinSeats ??
            _deriveMinSeatsFromCapacityFilter(_selectedCapacity));
    final String? effectiveMaxPrice = (maxPrice?.trim().isNotEmpty ?? false)
        ? maxPrice!.trim()
        : _selectedPublicMaxPrice;
    final String? effectiveSort = (sort?.trim().isNotEmpty ?? false)
        ? sort!.trim()
        : _selectedPublicSortId;

    final requestKey = [
      effectiveQuery ?? '',
      effectiveCategory ?? '',
      effectiveAcType ?? '',
      effectiveCity ?? '',
      effectiveMinSeats ?? '',
      effectiveMaxPrice ?? '',
      effectiveSort ?? '',
    ].join('|');

    if (_publicBusInFlight != null && _lastPublicBusRequestKey == requestKey) {
      return _publicBusInFlight!;
    }
    if (_hasLoadedPublicBuses &&
        _publicBusesError == null &&
        _lastPublicBusRequestKey == requestKey &&
        !forceRefresh) {
      return true;
    }

    _lastPublicBusRequestKey = requestKey;
    final int requestEpoch = ++_publicBusRequestEpoch;
    final future = _performFetchPublicBuses(
      requestKey: requestKey,
      requestEpoch: requestEpoch,
      query: effectiveQuery,
      category: effectiveCategory,
      acType: effectiveAcType,
      city: effectiveCity,
      minSeats: effectiveMinSeats,
      maxPrice: effectiveMaxPrice,
      sort: effectiveSort,
    );
    _publicBusInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_publicBusInFlight, future)) {
        _publicBusInFlight = null;
      }
    }
  }

  Future<bool> _performFetchPublicBuses({
    required String requestKey,
    required int requestEpoch,
    String? query,
    String? category,
    String? acType,
    String? city,
    String? minSeats,
    String? maxPrice,
    String? sort,
  }) async {
    _isPublicBusesLoading = true;
    _publicBusesError = null;
    notifyListeners();

    try {
      final response = await BusApiService.fetchPublicBusList(
        query: query,
        category: category,
        acType: acType,
        city: city,
        minSeats: minSeats,
        maxPrice: maxPrice,
        sort: sort,
      );

      // Discard stale out-of-order responses when filters changed or a newer request started.
      if (_lastPublicBusRequestKey != requestKey ||
          _publicBusRequestEpoch != requestEpoch) {
        return false;
      }

      if (response.error) {
        _publicBusesError = response.errorMsg.isNotEmpty
            ? response.errorMsg
            : 'Unable to load available vehicles.';
        return false;
      }

      _publicBuses = response.data;
      _publicBusesCount = response.count;
      _hasLoadedPublicBuses = true;
      _publicBusesError = null;
      return true;
    } on BusApiException catch (e) {
      if (_publicBusRequestEpoch != requestEpoch) {
        return false;
      }
      _publicBusesError = e.message;
      return false;
    } catch (_) {
      if (_publicBusRequestEpoch != requestEpoch) {
        return false;
      }
      _publicBusesError =
          'Unable to load available vehicles right now. Please try again.';
      return false;
    } finally {
      if (_publicBusRequestEpoch == requestEpoch) {
        _isPublicBusesLoading = false;
        notifyListeners();
      }
    }
  }
}

