import 'package:true_travels/owner_module/listing/config/owner_listing_dropdown_config.dart';

/// Single `{value, name}` dropdown option returned by API `2508`.
class BusDropdownOptionItem {
  final String value;
  final String name;

  const BusDropdownOptionItem({
    required this.value,
    required this.name,
  });

  static String parseSafeString(dynamic raw) {
    if (raw == null) return '';
    return raw.toString().trim();
  }

  factory BusDropdownOptionItem.fromJson(Map<String, dynamic> json) {
    final value = parseSafeString(json['value'] ?? json['id']);
    final name = parseSafeString(json['name'] ?? json['label'] ?? json['title']);
    return BusDropdownOptionItem(
      value: value,
      name: name,
    );
  }

  OwnerListingDropdownOption toConfigOption() {
    return OwnerListingDropdownOption(
      label: name,
      id: value,
    );
  }
}

/// Typed response model for TRUE BUS Dropdown Master List API (`type: 2508`, `action: all`).
class BusDropdownListResponseModel {
  final bool error;
  final String errorMsg;
  final Map<int, List<BusDropdownOptionItem>> listsById;
  final Map<String, dynamic> rawJson;

  const BusDropdownListResponseModel({
    required this.error,
    required this.errorMsg,
    required this.listsById,
    required this.rawJson,
  });

  List<BusDropdownOptionItem> get vehicleCategories =>
      listsById[OwnerListingDropdownConfig.vehicleCategoryListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get acTypes =>
      listsById[OwnerListingDropdownConfig.acTypeListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get seatingLayouts =>
      listsById[OwnerListingDropdownConfig.seatingLayoutListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get fuelTypes =>
      listsById[OwnerListingDropdownConfig.fuelTypeListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get amenities =>
      listsById[OwnerListingDropdownConfig.amenitiesListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get busStatuses =>
      listsById[OwnerListingDropdownConfig.listingStatusListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get tripTypes =>
      listsById[OwnerListingDropdownConfig.tripTypeListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get tripPurposes =>
      listsById[OwnerListingDropdownConfig.tripPurposeListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get bookingFors =>
      listsById[OwnerListingDropdownConfig.bookingForListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get altRelations =>
      listsById[OwnerListingDropdownConfig.altRelationListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get bookingStatuses =>
      listsById[OwnerListingDropdownConfig.bookingStatusListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get paymentMethods =>
      listsById[OwnerListingDropdownConfig.paymentMethodListId] ??
      const <BusDropdownOptionItem>[];

  List<BusDropdownOptionItem> get sortOptions =>
      listsById[OwnerListingDropdownConfig.sortListId] ??
      const <BusDropdownOptionItem>[];

  bool get hasAnyOptions => listsById.values.any((items) => items.isNotEmpty);

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    return normalized == 'true' || normalized == '1';
  }

  static String _normalizeKey(String raw) =>
      raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static Map<String, dynamic>? _asStringMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  static List<BusDropdownOptionItem> _parseOptionList(dynamic rawList) {
    dynamic target = rawList;
    final nestedMap = _asStringMap(rawList);
    if (nestedMap != null) {
      target = nestedMap['options'] ??
          nestedMap['items'] ??
          nestedMap['data'] ??
          nestedMap['list'] ??
          nestedMap['values'];
    }
    if (target is! List) return const <BusDropdownOptionItem>[];

    final parsed = <BusDropdownOptionItem>[];
    final seenValues = <String>{};
    for (final entry in target) {
      final map = _asStringMap(entry);
      if (map == null) continue;
      final item = BusDropdownOptionItem.fromJson(map);
      if (item.value.isEmpty || item.name.isEmpty) continue;
      if (seenValues.add(item.value)) {
        parsed.add(item);
      }
    }
    return List<BusDropdownOptionItem>.unmodifiable(parsed);
  }

  static int? _parseOptionalInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString().trim() ?? '');
  }

  static List<BusDropdownOptionItem> _findInMapByKey(
    Map<String, dynamic> source,
    String candidateKey,
  ) {
    if (source.containsKey(candidateKey)) {
      final items = _parseOptionList(source[candidateKey]);
      if (items.isNotEmpty) return items;
    }
    final normalizedCandidate = _normalizeKey(candidateKey);
    if (normalizedCandidate.isEmpty) return const <BusDropdownOptionItem>[];
    for (final entry in source.entries) {
      if (_normalizeKey(entry.key) == normalizedCandidate) {
        final items = _parseOptionList(entry.value);
        if (items.isNotEmpty) return items;
      }
    }
    return const <BusDropdownOptionItem>[];
  }

  static List<BusDropdownOptionItem> _extractForListId(
    Map<String, dynamic> root,
    Map<String, dynamic>? dataMap,
    List<dynamic>? dataList,
    Map<String, dynamic>? listIdsMap, {
    required int listId,
    required List<String> aliasKeys,
  }) {
    final String idStr = listId.toString();

    // 1. Direct lookup inside `data` map by list ID (`"899"`) or explicit `list_ids` mapping.
    if (dataMap != null) {
      if (dataMap.containsKey(idStr)) {
        final items = _parseOptionList(dataMap[idStr]);
        if (items.isNotEmpty) return items;
      }

      if (listIdsMap != null) {
        // 1a. Forward mapping (`{"899": "vehicle_category"}`)
        final forwardName = BusDropdownOptionItem.parseSafeString(
          listIdsMap[idStr],
        );
        if (forwardName.isNotEmpty) {
          final items = _findInMapByKey(dataMap, forwardName);
          if (items.isNotEmpty) return items;
        }

        // 1b. Backend live API 2508 format (`{"category": 898, "vehicle_category": 899, ...}`)
        for (final entry in listIdsMap.entries) {
          if (_parseOptionalInt(entry.value) == listId) {
            final items = _findInMapByKey(dataMap, entry.key);
            if (items.isNotEmpty) return items;
          }
        }
      }

      // 1c. Exact priority-ordered alias matching inside `data` map.
      for (final alias in aliasKeys) {
        final items = _findInMapByKey(dataMap, alias);
        if (items.isNotEmpty) return items;
      }
    }

    // 2. Group-array structure inside `data` (`[{"list_id": 899, "data": [...]}]`).
    if (dataList != null) {
      for (final rawGroup in dataList) {
        final group = _asStringMap(rawGroup);
        if (group == null) continue;
        final groupId = BusDropdownOptionItem.parseSafeString(
          group['list_id'] ?? group['id'],
        );
        if (groupId == idStr) {
          final items = _parseOptionList(group);
          if (items.isNotEmpty) return items;
        }
      }
    }

    // 3. Fallback: top-level array/map fields alongside `data` on root JSON (priority-ordered).
    for (final alias in [idStr, ...aliasKeys]) {
      final items = _findInMapByKey(root, alias);
      if (items.isNotEmpty) return items;
    }

    return const <BusDropdownOptionItem>[];
  }

  factory BusDropdownListResponseModel.fromJson(Map<String, dynamic> json) {
    final dataMap = _asStringMap(json['data']);
    final dataList = json['data'] is List ? (json['data'] as List) : null;
    final listIdsMap = _asStringMap(json['list_ids']);

    final Map<int, List<BusDropdownOptionItem>> parsedById =
        <int, List<BusDropdownOptionItem>>{
      OwnerListingDropdownConfig.vehicleCategoryListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.vehicleCategoryListId,
        aliasKeys: const ['899', 'vehicle_category', 'vehicle_categories'],
      ),
      OwnerListingDropdownConfig.acTypeListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.acTypeListId,
        aliasKeys: const ['900', 'ac_type', 'ac_types', 'actype'],
      ),
      OwnerListingDropdownConfig.seatingLayoutListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.seatingLayoutListId,
        aliasKeys: const ['901', 'seating_layout', 'seating_layouts'],
      ),
      OwnerListingDropdownConfig.fuelTypeListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.fuelTypeListId,
        aliasKeys: const ['902', 'fuel_type', 'fuel_types'],
      ),
      OwnerListingDropdownConfig.amenitiesListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.amenitiesListId,
        aliasKeys: const ['903', 'amenities', 'amenity'],
      ),
      OwnerListingDropdownConfig.listingStatusListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.listingStatusListId,
        aliasKeys: const [
          '904',
          'bus_status',
          'listing_status',
          'status',
          'statuses',
        ],
      ),
      OwnerListingDropdownConfig.tripTypeListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.tripTypeListId,
        aliasKeys: const ['905', 'trip_type', 'trip_types'],
      ),
      OwnerListingDropdownConfig.tripPurposeListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.tripPurposeListId,
        aliasKeys: const ['906', 'trip_purpose', 'trip_purposes', 'purpose'],
      ),
      OwnerListingDropdownConfig.bookingForListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.bookingForListId,
        aliasKeys: const ['907', 'booking_for'],
      ),
      OwnerListingDropdownConfig.altRelationListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.altRelationListId,
        aliasKeys: const ['908', 'alt_relation', 'relation'],
      ),
      OwnerListingDropdownConfig.bookingStatusListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.bookingStatusListId,
        aliasKeys: const ['909', 'booking_status'],
      ),
      OwnerListingDropdownConfig.paymentMethodListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.paymentMethodListId,
        aliasKeys: const ['910', 'payment_method', 'payment_methods'],
      ),
      OwnerListingDropdownConfig.sortListId: _extractForListId(
        json,
        dataMap,
        dataList,
        listIdsMap,
        listId: OwnerListingDropdownConfig.sortListId,
        aliasKeys: const ['911', 'sort', 'sort_options', 'sort_by'],
      ),
    };

    return BusDropdownListResponseModel(
      error: _parseBool(json['error']),
      errorMsg: BusDropdownOptionItem.parseSafeString(json['error_msg']),
      listsById: Map<int, List<BusDropdownOptionItem>>.unmodifiable(parsedById),
      rawJson: Map<String, dynamic>.unmodifiable(json),
    );
  }
}

