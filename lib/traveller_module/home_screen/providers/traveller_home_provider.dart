import 'package:flutter/foundation.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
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
  String _searchQuery = '';

  // Filter State
  String _selectedVehicleType = 'All';
  String _selectedCapacity = 'Any';
  Set<String> _selectedAmenities = {'All'};
  String _selectedFuelType = 'Any';

  // Existing Home "Where To Go" showcase vehicles combined with temporary
  // Van and Urbania demo entries from DemoVehicleData.
  List<Map<String, dynamic>> _homeVehicles = [
    const {
      'vehicle_id': 'home_bus_01',
      'title': 'Luxury Tourist Bus',
      'ownerVehicleType': 'Luxury Bus',
      'category': categoryBus,
      'rating': '4.5',
      'subtitle': 'Comfortable group travel for every journey...',
      'image': 'Assets/traveller_module/home_assets/bus_example_image_1.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/bus_example_image_1.png',
      'luggageSpace': 'Yes',
      'hasAc': true,
      'amenities': [
        'Air Conditioned',
        'Reclining',
        'Luggage Space',
        'Charging',
      ],
      'isDemo': true,
      'features': [
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'name': 'Air Conditioned',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'name': 'Reclining',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/lagage_icon_1.png',
          'name': 'Luggage Space',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/battery_icon.png',
          'name': 'Charging',
        },
      ],
    },
    const {
      'vehicle_id': 'home_tempo_01',
      'title': 'Tempo Traveller',
      'ownerVehicleType': 'Traveler',
      'category': categoryTempoTraveller,
      'rating': '4.5',
      'subtitle': 'Comfortable group travel for every journey...',
      'image':
          'Assets/traveller_module/home_assets/traveler_example_image_1.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/traveler_example_image_1.png',
      'luggageSpace': 'Yes',
      'hasAc': true,
      'amenities': [
        'Air Conditioned',
        'Reclining',
        'Luggage Space',
        'Charging',
      ],
      'isDemo': true,
      'features': [
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'name': 'Air Conditioned',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'name': 'Reclining',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/lagage_icon_1.png',
          'name': 'Luggage Space',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/battery_icon.png',
          'name': 'Charging',
        },
      ],
    },
    const {
      'vehicle_id': 'home_bus_02',
      'title': 'Luxury Tourist Bus',
      'ownerVehicleType': 'Luxury Bus',
      'category': categoryBus,
      'rating': '4.5',
      'subtitle': 'Comfortable group travel for every journey...',
      'image': 'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
      'luggageSpace': 'Yes',
      'hasAc': true,
      'amenities': [
        'Air Conditioned',
        'Reclining',
        'Luggage Space',
        'Charging',
      ],
      'isDemo': true,
      'features': [
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'name': 'Air Conditioned',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'name': 'Reclining',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/lagage_icon_1.png',
          'name': 'Luggage Space',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/battery_icon.png',
          'name': 'Charging',
        },
      ],
    },
    const {
      'vehicle_id': 'home_tempo_02',
      'title': 'Tempo Traveller',
      'ownerVehicleType': 'Traveler',
      'category': categoryTempoTraveller,
      'rating': '4.5',
      'subtitle': 'Comfortable group travel for every journey...',
      'image': 'Assets/traveller_module/home_assets/homescreen_image_4.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/homescreen_image_4.png',
      'luggageSpace': 'Yes',
      'hasAc': true,
      'amenities': [
        'Air Conditioned',
        'Reclining',
        'Luggage Space',
        'Charging',
      ],
      'isDemo': true,
      'features': [
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'name': 'Air Conditioned',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'name': 'Reclining',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/lagage_icon_1.png',
          'name': 'Luggage Space',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/battery_icon.png',
          'name': 'Charging',
        },
      ],
    },
    DemoVehicleData.verifiedApprovedDummyVehicle,
    ...DemoVehicleData.vanAndUrbaniaVehicles,
  ];

  // Vehicle catalog list preserving existing Bus & Tempo Traveller items,
  // extended with temporary Van & Urbania demo records.
  List<Map<String, dynamic>> _catalogVehicles = [
    const {
      'vehicle_id': 'cat_bus_01',
      'title': 'Tourist Bus',
      'ownerVehicleType': 'Luxury Bus',
      'category': categoryBus,
      'seatingCapacity': 44,
      'rating': '4.7',
      'reviews': '(210)',
      'image':
          'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
      'hasAc': true,
      'amenities': ['AC', 'Reclining', 'Music'],
      'isDemo': true,
      'tags': [
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': '44 Seater',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'label': 'AC',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': 'Reclining',
        },
      ],
      'featureIcon': 'Assets/traveller_module/home_assets/music_icon_1.png',
      'feature': 'Audio & Mic System',
    },
    const {
      'vehicle_id': 'cat_tempo_01',
      'title': 'Traveller Van',
      'ownerVehicleType': 'Traveler',
      'category': categoryTempoTraveller,
      'seatingCapacity': 17,
      'rating': '4.6',
      'reviews': '(84)',
      'image': 'Assets/traveller_module/home_assets/vehicle_example_image_2.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/vehicle_example_image_2.png',
      'hasAc': true,
      'amenities': ['AC', 'Reclining', 'Charging'],
      'isDemo': true,
      'tags': [
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': '17 Seater',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'label': 'AC',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': 'Reclining',
        },
      ],
      'featureIcon': 'Assets/traveller_module/images/charging_icon_1.png',
      'feature': 'Charging',
    },
    const {
      'vehicle_id': 'cat_bus_02',
      'title': 'Tourist Bus',
      'ownerVehicleType': 'Luxury Bus',
      'category': categoryBus,
      'seatingCapacity': 44,
      'rating': '4.7',
      'reviews': '(210)',
      'image': 'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
      'exteriorPhoto':
          'Assets/traveller_module/home_assets/vehicle_example_image_3.png',
      'hasAc': true,
      'amenities': ['AC', 'Reclining', 'Music'],
      'isDemo': true,
      'tags': [
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': '44 Seater',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/ac_icone_1.png',
          'label': 'AC',
        },
        {
          'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
          'label': 'Reclining',
        },
      ],
      'featureIcon': 'Assets/traveller_module/home_assets/music_icon_1.png',
      'feature': 'Audio & Mic System',
    },
    DemoVehicleData.verifiedApprovedDummyVehicle,
    ...DemoVehicleData.vanAndUrbaniaVehicles,
  ];

  int get currentNavIndex => _currentNavIndex;
  String? get selectedCatalogCategory => _selectedCatalogCategory;
  String get searchQuery => _searchQuery;
  String get normalizedSearchQuery => normalizeSearchText(_searchQuery);
  bool get hasSearchQuery => normalizedSearchQuery.isNotEmpty;
  String get selectedVehicleType => _selectedVehicleType;
  String get selectedCapacity => _selectedCapacity;
  Set<String> get selectedAmenities => Set.unmodifiable(_selectedAmenities);
  String get selectedFuelType => _selectedFuelType;
  bool get hasActiveAdvancedFilters =>
      _selectedVehicleType != 'All' ||
      _selectedCapacity != 'Any' ||
      (_selectedAmenities.isNotEmpty && !_selectedAmenities.contains('All')) ||
      _selectedFuelType != 'Any';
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
  /// eligible Customer Home or Catalog inventories without matching pending,
  /// rejected, or unverified entries.
  CustomerVehicleModel? findVehicleById(String? vehicleId) {
    final trimmed = (vehicleId ?? '').trim();
    if (trimmed.isEmpty) return null;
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
      if (fuel == null ||
          normalizeSearchText(fuel) != normalizeSearchText(_selectedFuelType)) {
        return false;
      }
    }

    return true;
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
    required String capacity,
    required Set<String> amenities,
    required String fuelType,
  }) {
    _selectedVehicleType = vehicleType;
    _selectedCapacity = capacity;
    _selectedAmenities = Set<String>.from(amenities);
    _selectedFuelType = fuelType;
    notifyListeners();
  }

  void resetFilters() {
    _selectedVehicleType = 'All';
    _selectedCapacity = 'Any';
    _selectedAmenities = {'All'};
    _selectedFuelType = 'Any';
    notifyListeners();
  }
}

